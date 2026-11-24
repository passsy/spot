import 'dart:async';
import 'dart:core' as core;
import 'dart:core';
import 'dart:ui' as ui;

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nanoid2/nanoid2.dart';
import 'package:spot/spot.dart';
import 'package:spot/src/flutter/frame_clock.dart';
import 'package:spot/src/screenshot/screenshot.dart'
    as self
    show takeScreenshot;
import 'package:spot/src/screenshot/screenshot_web.dart'
    if (dart.library.io) 'package:spot/src/screenshot/screenshot_io.dart';
import 'package:spot/src/utils/once_per_test.dart';
import 'package:spot/src/utils/stack_trace_frames.dart';
import 'package:stack_trace/stack_trace.dart';

export 'package:stack_trace/stack_trace.dart' show Frame;

/// Takes a screenshot of the entire screen or a single widget.
///
/// Provide a [selector], [snapshot] or [element] to take a screenshot of.
/// When the screenshot is taken from a larger than just your widget, wrap your
/// widget with a [RepaintBoundary] to indicate where the screenshot should be
/// taken.
///
/// Use [name] to make it easier to identify the screenshot in the file system.
/// By default, a random name is generated prefixed with the test file name and
/// line number.
Future<Screenshot> takeScreenshot({
  Element? element,
  WidgetSnapshot? snapshot,
  WidgetSelector? selector,
  List<ScreenshotAnnotator> annotators = const [],
  String? name,
  bool print = true,
  double? devicePixelRatio,
}) async {
  assert(devicePixelRatio == null || devicePixelRatio > 0.0);
  // A screenshot is spot in use, and it only shows the frame it was taken in,
  // which the frame number is what dates.
  FrameClock.startCounting();
  final binding = TestWidgetsFlutterBinding.instance;
  final pixelRatio =
      devicePixelRatio ??
      binding.platformDispatcher.implicitView?.devicePixelRatio ??
      1.0;

  final Frame? frame = _caller();
  final liveElement = _findSingleElement(
    element: element,
    snapshot: snapshot,
    selector: selector,
  );

  final captureRenderObject = _findCaptureRenderObject(liveElement);
  final ui.Image? plainImage = await binding.runAsync(() async {
    return await _captureImage(liveElement);
  });
  if (plainImage == null) {
    throw 'Could not take screenshot, see the logs for more details';
  }

  String callerFileName() {
    final file = frame?.uri.pathSegments.last.replaceFirst('.dart', '');
    final line = frame?.line;
    if (file != null && line != null) {
      return '${file}_$line';
    }
    if (file != null) {
      return file;
    }
    return 'unknown';
  }

  final String screenshotName = () {
    final String n;
    if (name != null) {
      // escape /
      n = Uri.encodeQueryComponent(name);
    } else {
      n = callerFileName();
    }
    // always append a unique id to avoid name collisions
    final uniqueId = nanoid(length: 5);
    return '$n-$uniqueId';
  }();

  final screenshot = Screenshot.fromImage(
    image: plainImage,
    pixelRatio: pixelRatio,
    name: screenshotName,
    initiator: frame,
    captureRenderObject: captureRenderObject,
    capturePaintBounds: captureRenderObject.paintBounds,
  );

  if (annotators.isNotEmpty) {
    await renderAnnotationLayers(screenshot, annotators);
  }

  if (kIsWeb) {
    return screenshot;
  }

  final String filePath = await screenshot.createTempPngFile();

  if (print) {
    final frame = screenshot.initiator;
    // ignore: avoid_print
    core.print(
      'Screenshot file://$filePath\n'
      '  taken at ${frame?.member} ${frame?.uri}:${frame?.line}:${frame?.column}',
    );
  }

  return screenshot;
}

/// Allows taking screenshot synchronously for the [timeline]
extension TimelineSyncScreenshot on Timeline {
  /// Takes a screenshot of the entire screen or a single widget.
  /// This method returns synchronously but does not actually write the image to disk until the test has completed.
  ///
  /// This method is only intended to be used within the [timeline]
  Screenshot takeScreenshotSync({
    Element? element,
    WidgetSnapshot? snapshot,
    WidgetSelector? selector,
    String? name,
    List<ScreenshotAnnotator> annotators = const [],
    double? devicePixelRatio,
  }) {
    assert(devicePixelRatio == null || devicePixelRatio > 0.0);
    final binding = TestWidgetsFlutterBinding.instance;
    final pixelRatio =
        devicePixelRatio ??
        binding.platformDispatcher.implicitView?.devicePixelRatio ??
        1.0;

    final stack = StackTrace.current;

    if (timeline.mode == TimelineMode.off) {
      final frame = _caller(stack: stack);
      // ignore: avoid_print
      print(
        'Warning: The timeline is off, do not take screenshots for the timeline\n'
        ' at ${frame?.member} ${frame?.uri}:${frame?.line}:${frame?.column}',
      );
    }
    final liveElement = _findSingleElement(
      element: element,
      snapshot: snapshot,
      selector: selector,
    );

    final captureRenderObject = _findCaptureRenderObject(liveElement);
    final screenshot = _LazyScreenshot(
      name: name == null ? null : Uri.encodeQueryComponent(name),
      stack: stack,
      raster: _captureRasterSync(liveElement),
      pixelRatio: pixelRatio,
      captureRenderObject: captureRenderObject,
      capturePaintBounds: captureRenderObject.paintBounds,
    );

    // At the end of the test, do the actual screenshot processing, because runAsync must be awaited or it crashes
    if (annotators.isNotEmpty) {
      timeline.addScreenshotProcessing(() async {
        await renderAnnotationLayers(screenshot, annotators);
      });
    }

    return screenshot;
  }
}

/// Annotations already rendered for the running test.
///
/// An annotator whose [_AnnotationKey] is already in here draws what is
/// already drawn, and rendering plus encoding it again costs around 30ms. A
/// test that asserts on the same widgets repeatedly produces the same overlay
/// every time, so most of a report's annotations are repeats.
final Map<_AnnotationKey, ScreenshotAnnotation> _annotationCache = {};

/// Everything an annotation's pixels depend on.
typedef _AnnotationKey = ({
  Type annotatorType,
  _ValueList annotatorKey,
  int width,
  int height,
  double devicePixelRatio,
  Size viewSize,
});

/// A list compared by its items, which is what carries a
/// [ScreenshotAnnotator.cacheKey] into [_AnnotationKey].
///
/// A record cannot: record equality compares fields with `==`, and two
/// distinct lists are never `==`, so a record holding the key would never
/// match another annotator's.
class _ValueList {
  _ValueList(this.values) : _hash = _hashDeep(values);

  final List<Object?> values;
  final int _hash;

  @override
  bool operator ==(Object other) =>
      other is _ValueList && _equalDeep(values, other.values);

  @override
  int get hashCode => _hash;
}

/// Hashes lists by their items, so a key holding one still hashes by value.
///
/// Anything else falls through to its own [Object.hashCode], which for a type
/// without value equality is its identity. That costs a cache miss and cannot
/// produce a wrong hit, because [_equalDeep] stops at the same types.
int _hashDeep(Object? value) =>
    value is List ? Object.hashAll(value.map(_hashDeep)) : value.hashCode;

bool _equalDeep(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (!_equalDeep(a[i], b[i])) {
        return false;
      }
    }
    return true;
  }
  return a == b;
}

/// Drops the annotations rendered for an earlier test.
///
/// A test disposes the images it rendered when it ends, so nothing may be
/// carried across. Scoping by the running test rather than by a timeline
/// teardown covers `takeScreenshot`, which renders annotations whether a
/// timeline exists or not.
final _clearAnnotations = OncePerTest(_annotationCache.clear);

/// Renders all [annotators] as separate layers into the [screenshot].
Future<void> renderAnnotationLayers(
  Screenshot screenshot,
  List<ScreenshotAnnotator> annotators,
) async {
  _clearAnnotations.runOnNewTest();
  // An annotator draws from the view it renders in, not from its inputs
  // alone: [ArrowAnnotator] scales its coordinates by the device pixel ratio,
  // and [CrosshairAnnotator] maps the view's logical size onto the image.
  // Neither is implied by the image, which is the captured repaint boundary
  // and not the view: a ratio change with the physical size held still leaves
  // the image exactly as large as before, and a boundary of a fixed size keeps
  // its pixels while the view around it resizes.
  final binding = TestWidgetsFlutterBinding.instance;
  final devicePixelRatio =
      binding.platformDispatcher.implicitView?.devicePixelRatio ?? 1.0;
  // Read the way [CrosshairAnnotator] reads it, so the two cannot drift.
  // ignore: deprecated_member_use
  final viewSize = binding.renderView.size;
  for (final annotator in annotators) {
    final cacheKey = annotator.cacheKey;
    if (cacheKey == null) {
      // No key, so nothing about this annotator can be recognised again.
      screenshot.addAnnotation(await renderAnnotation(screenshot, annotator));
      continue;
    }
    final key = (
      // The type too, so two annotators that happen to key on the same value,
      // an Offset say, are not taken for each other.
      annotatorType: annotator.runtimeType,
      annotatorKey: _ValueList(cacheKey),
      width: screenshot.width,
      height: screenshot.height,
      devicePixelRatio: devicePixelRatio,
      viewSize: viewSize,
    );
    final annotation = _annotationCache[key] ??= await renderAnnotation(
      screenshot,
      annotator,
    );
    screenshot.addAnnotation(annotation);
  }
}

/// Renders a single annotator to a single layer [ScreenshotAnnotation]
Future<ScreenshotAnnotation> renderAnnotation(
  Screenshot screenshot,
  ScreenshotAnnotator annotator,
) async {
  final binding = TestWidgetsFlutterBinding.instance;
  final annotation = await binding.runAsync(() async {
    // Create transparent image the same size as plainImage to start with
    final ui.Image transparentBackground = _transparentImage(
      screenshot.width,
      screenshot.height,
    );

    final image = await annotator.annotate(transparentBackground);

    final String screenshotName = () {
      // escape /
      final String n = Uri.encodeQueryComponent(annotator.name);
      // always append a unique id to avoid name collisions
      final uniqueId = nanoid(length: 5);
      return '$n-$uniqueId';
    }();

    final annotationScreenshot = Screenshot.fromImage(
      image: image,
      pixelRatio: screenshot.pixelRatio,
      name: screenshotName,
    );

    transparentBackground.dispose();

    return ScreenshotAnnotation(
      image: annotationScreenshot,
      name: annotator.name,
    );
  });

  return annotation!;
}

/// A screenshot taken in a widget test of a single widget or the entire screen.
///
/// It holds a reference to the plain pixels or [ui.Image] and contains
/// additional layers (annotations) that draw on top of the screenshot to
/// highlight certain areas.
class Screenshot extends ImageDataRef {
  /// Creates a [Screenshot] that holds the bytes of the image
  Screenshot({
    required super.bytes,
    required super.width,
    required super.height,
    required super.pixelRatio,
    required super.name,
    this.initiator,
    this.captureRenderObject,
    this.capturePaintBounds,
  });

  /// Creates a [Screenshot] that holds a reference to a [ui.Image] and later loads the actual bytes
  Screenshot.fromImage({
    required super.image,
    required super.pixelRatio,
    required super.name,
    this.initiator,
    this.captureRenderObject,
    this.capturePaintBounds,
  }) : super.fromImage();

  Screenshot._lazy({
    required super.raster,
    required super.pixelRatio,
    this.captureRenderObject,
    this.capturePaintBounds,
  })  : initiator = null,
        super._lazy(name: '');

  /// Returns the screenshot as File
  ///
  /// This method is deprecated and will be removed in the future.
  ///
  /// Use the async [createTempPngFile()] instead, which also works on web
  @Deprecated('Use createTempPngFile() instead')
  dynamic /*File?*/ get file {
    if (kIsWeb) {
      return null;
    }
    final bytes = readPngBytesSync();
    final path = createSpotTempFile('$name.png', bytes);
    return fileFromPath(path);
  }

  /// Merges the image itself and all annotations into a single image
  Future<ImageDataRef> flattenedImage() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final binding = TestWidgetsFlutterBinding.instance;
    await binding.runAsync(() async {
      final base = await readImage();
      canvas.drawImage(base, Offset.zero, Paint());
      for (final annotation in annotations) {
        final image = await annotation.image.readImage();
        canvas.drawImage(image, Offset.zero, Paint());
      }
    });
    final merged = recorder.endRecording().toImageSync(width, height);
    return ImageDataRef.fromImage(
      image: merged,
      pixelRatio: pixelRatio,
      name: '$name-flattened',
    );
  }

  /// Call stack of the code that initiated the screenshot
  final Frame? initiator;

  /// The repaint boundary used as the coordinate space for this screenshot.
  ///
  /// This is only retained while the widget test is running so timeline
  /// metadata can map render boxes onto the exported image.
  final RenderObject? captureRenderObject;

  /// The part of [captureRenderObject] that was rendered into the screenshot.
  final Rect? capturePaintBounds;

  final List<ScreenshotAnnotation> _annotations = [];

  /// The annotations which have been added to the raw screenshot
  List<ScreenshotAnnotation> get annotations =>
      _annotations.toList(growable: false);

  /// Adds an annotation to the screenshot
  void addAnnotation(ScreenshotAnnotation annotation) {
    assert(annotation.image.width == width);
    assert(annotation.image.height == height);
    _annotations.add(annotation);
  }

  /// Removes an annotation from the screenshot
  void removeAnnotation(ScreenshotAnnotation annotation) {
    _annotations.remove(annotation);
  }
}

/// A timeline screenshot that finds its caller, and the file name made from
/// it, only when either is read.
///
/// Parsing the stack trace of every screenshot took 2% of the CPU of robot
/// tests, though only a timeline report reads it.
class _LazyScreenshot extends Screenshot {
  _LazyScreenshot({
    required String? name,
    required StackTrace stack,
    required super.raster,
    required super.pixelRatio,
    super.captureRenderObject,
    super.capturePaintBounds,
  })  : _givenName = name,
        _stack = stack,
        super._lazy();

  final String? _givenName;
  final StackTrace _stack;

  late final Frame? _initiator = _caller(stack: _stack);

  @override
  Frame? get initiator => _initiator;

  @override
  String get name => _name;

  late final String _name = () {
    final frame = initiator;
    final file = frame?.uri.pathSegments.last.replaceFirst('.dart', '');
    final line = frame?.line;
    // Using ':' in a file name is not portable across all platforms (Windows
    // rejects it), so the line follows an '_'.
    final n = _givenName ??
        (file == null ? 'unknown' : (line == null ? file : '${file}_$line'));
    // always append a unique id to avoid name collisions
    return '$n-${nanoid(length: 5)}';
  }();
}

/// A reference to image data (raw pixels or a [ui.Image])
class ImageDataRef {
  /// Creates a [ImageDataRef] that holds the bytes of the image
  ImageDataRef({
    required Uint8List bytes,
    required this.width,
    required this.height,
    required this.pixelRatio,
    required this.name,
  }) : _bytes = bytes,
       _image = null;

  /// Creates a [ImageDataRef] that holds a reference to a [ui.Image] and later loads the actual bytes
  ImageDataRef.fromImage({
    required ui.Image image,
    required this.pixelRatio,
    required this.name,
  }) : _image = image.clone(),
       _bytes = null,
       width = image.width,
       height = image.height {
    assert(_image != null || _bytes != null);
    timeline.addTearDown(() {
      _image?.dispose();
      _image = null;
    });
  }

  ImageDataRef._lazy({
    required _LazyRaster raster,
    required this.pixelRatio,
    required this.name,
  })  : _raster = raster,
        _image = null,
        _bytes = null,
        width = raster.width,
        height = raster.height;

  /// The name of the file, without file extension
  final String name;

  /// Pixels not rasterized yet, which most screenshots of a passing test
  /// never are. The raster is shared, so this never disposes it.
  _LazyRaster? _raster;

  /// The raw image before it is converted to bytes
  ui.Image? _image;

  /// The raw bytes in raw RGBA format, 8bits per channel
  Uint8List? _bytes;

  /// Reads the raw bytes from [_image].
  ///
  /// Noop when the default Screenshot constructor was used
  Future<void> materialize() async {
    if (_bytes != null) {
      // already materialized
      return;
    }
    final image = _image ?? _raster!.image;
    final ByteData? byteData =
        // ignore: avoid_redundant_argument_values
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) {
      throw 'Could not read raw bytes from ui.Image';
    }
    _image?.dispose();
    _bytes = byteData.buffer.asUint8List();
    _image = null;
    _raster = null;
  }

  /// Returns true when the image data is already available as raw bytes
  ///
  /// Returns false when the data has to be extracted async from the [ui.Image] first
  bool get isMaterialized => _bytes != null;

  /// Returns the image as a [ui.Image]
  Future<ui.Image> readImage() async {
    if (_image != null) {
      return _image!;
    }
    if (_raster != null) {
      return _raster!.image;
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      _bytes!,
      width,
      height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return await completer.future;
  }

  /// The pixel data in raw RGBA format, 8bits per channel
  Future<Uint8List> readBytes() {
    if (isMaterialized) {
      return Future.value(_bytes!);
    }
    return materialize().then((_) => _bytes!);
  }

  /// The pixel data in PNG format
  Future<Uint8List> readPngBytes() {
    if (isMaterialized) {
      return Future.value(readPngBytesSync());
    }
    return materialize().then((_) => readPngBytesSync());
  }

  /// The pixel data in PNG format
  Uint8List readPngBytesSync() {
    final b = _bytes;
    if (b == null) {
      throw 'Cannot read PNG bytes, because the screenshot was not materialized yet, call materialize() first';
    }
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: b.buffer,
      // ignore: avoid_redundant_argument_values
      format: img.Format.uint8,
      order: img.ChannelOrder.rgba,
      numChannels: 4,
    );
    final Uint8List pngBytes = img.encodePng(image);
    return pngBytes;
  }

  /// Creates a temporary file on disk with the screenshot as png, returns the absolute path to the file as String
  Future<String> createTempPngFile() async {
    final binding = TestWidgetsFlutterBinding.instance;
    final path = await binding.runAsync(() async {
      final pngBytes = await readPngBytes();
      return createSpotTempFile('$name.png', pngBytes);
    });
    return path!;
  }

  /// The file on disk that contains the screenshot
  final int width;

  /// The width of the screenshot in pixels are represented in [bytes]
  int get logicalWidth => width ~/ pixelRatio;

  /// The height of the screenshot in pixels are represented in [bytes]
  final int height;

  /// The height of the screenshot in logical pixels
  int get logicalHeight => height ~/ pixelRatio;

  /// The pixel ratio of the device that took the screenshot
  ///
  /// A pixel ratio of 2.0 means that the image has 800 pixels where the
  /// device has 400 logical pixels
  final double pixelRatio;
}

/// Additional information about elements on the screenshot like a crosshair or a rect
class ScreenshotAnnotation {
  /// The pixels annotating the screenshot
  final ImageDataRef image;

  /// The name of the annotation
  final String name;

  /// Creates a screenshot annotation
  ScreenshotAnnotation({required this.image, required this.name});
}

/// Provides the ability to create screenshots of a [WidgetSelector]
extension SelectorScreenshotExtension<W extends Widget> on WidgetSelector<W> {
  /// Takes as screenshot of the widget that can be found by this selector.
  Future<Screenshot> takeScreenshot({String? name}) {
    return self.takeScreenshot(selector: this, name: name);
  }
}

/// Provides the ability to create screenshots of a [WidgetSnapshot]
extension SnapshotScreenshotExtension<W extends Widget> on WidgetSnapshot<W> {
  /// Takes as screenshot of the widget that was captured in this snapshot.
  ///
  /// The snapshot must have been taken at the same frame
  Future<Screenshot> takeScreenshot({String? name}) {
    return self.takeScreenshot(snapshot: this, name: name);
  }
}

/// Provides the ability to create screenshots of an [Element]
extension ElementScreenshotExtension on Element {
  /// Takes as screenshot of this element
  ///
  /// The element must be mounted
  Future<Screenshot> takeScreenshot({String? name}) {
    return self.takeScreenshot(element: this, name: name);
  }
}

/// Given either [element], [snapshot] or [selector], finds the currently single mounted [Element] in the widget tree
///
/// Without any of the three parameters, the entire app is screenshotted
Element _findSingleElement({
  Element? element,
  WidgetSnapshot? snapshot,
  WidgetSelector? selector,
}) {
  final binding = TestWidgetsFlutterBinding.instance;
  if (selector != null) {
    // taking a fresh snapshot guarantees an element that is currently in the
    // tree and can be screenshotted
    final snapshot = selector.snapshot().existsOnce();
    return snapshot.element;
  }

  if (snapshot != null) {
    final elements = snapshot.discovered;
    if (elements.length > 1) {
      throw StateError(
        'Screenshots can only be taken of a single element. '
        'The snapshot of ${snapshot.selector} contains ${elements.length} elements. '
        'Use a more specific selector to narrow down the scope of the screenshot.',
      );
    }
    final element = elements.first.element;
    if (!element.mounted) {
      throw StateError(
        'Cannot take a screenshot of snapshot, because it is not mounted anymore. '
        'Only Elements that are currently mounted can be screenshotted.',
      );
    }
    if (snapshot.discoveredWidget != element.widget) {
      throw StateError(
        'Cannot take a screenshot of snapshot, because the Element has been updated since the snapshot was taken. '
        'This happens when the widget tree is rebuilt.',
      );
    }
    return element;
  }

  if (element != null) {
    if (!element.mounted) {
      throw StateError(
        'Cannot take a screenshot of Element, because it is not mounted anymore. '
        'Only Elements that are currently mounted can be screenshotted.',
      );
    }
    return element;
  }

  // fallback to screenshotting the entire app
  // Deprecated, but as of today there is no multi-window support for widget tests
  // ignore: deprecated_member_use
  return binding.renderViewElement!;
}

/// Render the closest [RepaintBoundary] of the [element] into an image.
///
/// See also:
///
///  * [OffsetLayer.toImage] which is the actual method being called.
///  * [_captureImageSync] sync version with known memory leak issue
Future<ui.Image> _captureImage(Element element) async {
  final renderObject = _findCaptureRenderObject(element);

  final OffsetLayer layer = renderObject.debugLayer! as OffsetLayer;
  final ui.Image image = await layer.toImage(renderObject.paintBounds);

  if (element.renderObject is RenderBox) {
    final expectedSize = (element.renderObject as RenderBox?)!.size;
    if (expectedSize.width != image.width ||
        expectedSize.height != image.height) {
      // ignore: avoid_print
      print(
        'Warning: The screenshot captured of ${element.toStringShort()} is '
        'larger (${image.width}, ${image.height}) than '
        '${element.toStringShort()} (${expectedSize.width}, ${expectedSize.height}) itself.\n'
        'Wrap the ${element.toStringShort()} in a RepaintBoundary to be able to capture only that layer. ',
      );
    }
  }

  return image;
}

/// Captures the closest [RepaintBoundary] of the [element], to be rasterized
/// when its pixels are read.
_LazyRaster _captureRasterSync(Element element) {
  final renderObject = _findCaptureRenderObject(element);
  final raster = _rasterForFrame(renderObject);

  if (element.renderObject is RenderBox) {
    final expectedSize = (element.renderObject as RenderBox?)!.size;
    if (expectedSize.width != raster.width ||
        expectedSize.height != raster.height) {
      // ignore: avoid_print
      print(
        'Warning: The screenshot captured of ${element.toStringShort()} is '
        'larger (${raster.width}, ${raster.height}) than '
        '${element.toStringShort()} (${expectedSize.width}, ${expectedSize.height}) itself.\n'
        'Wrap the ${element.toStringShort()} in a RepaintBoundary to be able to capture only that layer. ',
      );
    }
  }

  return raster;
}

/// The layers of one repaint boundary in one frame, rasterized on first read.
///
/// Rasterizing is what a screenshot costs, roughly 30ms for a full screen,
/// while building the scene only records the layers. The timeline reads the
/// pixels of a passing test's screenshots only when it writes a report, so
/// most screenshots are never rasterized at all.
class _LazyRaster {
  _LazyRaster(OffsetLayer layer, Rect bounds)
      : width = bounds.width.ceil(),
        height = bounds.height.ceil(),
        _scene = _buildScene(layer, bounds) {
    timeline.addTearDown(_dispose);
    if (kIsWeb) {
      // The web engine reuses the layers of a scene for the next frame, which
      // leaves a scene rasterized after that frame blank.
      image;
    }
  }

  final int width;
  final int height;
  ui.Scene? _scene;
  ui.Image? _image;

  /// The pixels, owned by this raster until the test ends.
  ui.Image get image {
    final image = _image;
    if (image != null) {
      return image;
    }
    final scene = _scene!;
    _scene = null;
    try {
      return _image = scene.toImageSync(width, height);
    } finally {
      scene.dispose();
    }
  }

  void _dispose() {
    _scene?.dispose();
    _scene = null;
    _image?.dispose();
    _image = null;
  }

  /// What [OffsetLayer.toImageSync] rasterizes, at a pixel ratio of 1.
  static ui.Scene _buildScene(OffsetLayer layer, Rect bounds) {
    final builder = ui.SceneBuilder();
    builder.pushTransform(
      Matrix4.translationValues(
        -(bounds.left + layer.offset.dx),
        -(bounds.top + layer.offset.dy),
        0,
      ).storage,
    );
    return layer.buildScene(builder);
  }
}

/// The capture of each repaint boundary already taken in the current frame.
///
/// A layer tree cannot repaint between frames, so every screenshot of one
/// repaint boundary within a frame is the same image. Assertions run in
/// bursts between pumps and each one records a screenshot for the timeline,
/// so capturing the same screen several times over is the common case rather
/// than a corner one.
final Map<RenderObject, _LazyRaster> _rasterCache = {};
int _rasterFrame = -1;

/// Forgets the captures of an earlier test, whose render tree is gone.
final _scopeRastersToTest = OncePerTest(() {
  _rasterCache.clear();
  // The map is keyed by RenderObject, so without this a finished test's
  // render tree stays alive until a later test happens to capture again.
  addTearDown(_rasterCache.clear);
});

/// The current frame's capture of [renderObject].
_LazyRaster _rasterForFrame(RenderObject renderObject) {
  _scopeRastersToTest.runOnNewTest();
  final frame = FrameClock.frameNumberInProcess;
  if (frame != _rasterFrame) {
    _rasterFrame = frame;
    _rasterCache.clear();
  }
  return _rasterCache[renderObject] ??= _LazyRaster(
    renderObject.debugLayer! as OffsetLayer,
    renderObject.paintBounds,
  );
}

/// The closest [RepaintBoundary] at or above [element], which is the layer a
/// screenshot can be rendered from.
RenderObject _findCaptureRenderObject(Element element) {
  assert(element.renderObject != null);
  RenderObject renderObject = element.renderObject!;
  while (!renderObject.isRepaintBoundary) {
    // ignore: unnecessary_cast
    renderObject = renderObject.parent! as RenderObject;
  }
  return renderObject;
}

/// Renders a transparent image of the given size
ui.Image _transparentImage(int width, int height) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final ui.Image transparentImage = picture.toImageSync(width, height);
  return transparentImage;
}

/// Returns the frame in the call stack that is most useful for identifying for
/// humans
Frame? _caller({StackTrace? stack}) {
  final trace = stack != null ? Trace.parse(stack.toString()) : Trace.current();
  final relevantLines = resolveFrames(trace.frames).where((line) {
    if (line.isCore) return false;
    if (kIsWeb) {
      if (line.toString().startsWith('../')) {
        // usually from external packages, or from the dart sdk
        // ../packages/spot/src/widgets/wrap.g.dart.js 14322:88 in _caller
        // ../dart-sdk/lib/_internal/js_dev_runtime/patch/async_patch.dart 647:23 in <fn>
        return false;
      }
      // Since Flutter 3.47, DDC serves sdk and package frames without the
      // leading ../, making their uris absolute like
      // http://localhost:53285/dart-sdk/lib/_internal/js_dev_runtime/patch/async_patch.dart
      final path = line.uri.path;
      if (path.startsWith('/dart-sdk/') || path.startsWith('/packages/')) {
        return false;
      }
    }
    final url = line.uri.toString();
    if (url.contains('package:spot')) return false;
    if (url.startsWith('package:flutter_test')) return false;
    return true;
  }).toList();
  // Prefer frames outside package:stack_trace. Its zone instrumentation
  // frames surface before the actual caller on web since Flutter 3.47, but
  // on older Flutter versions they can be the only frame left (e.g. for
  // drag events on Flutter 3.10), so they remain as fallback.
  final Frame? bestGuess =
      relevantLines.firstOrNullWhere(
        (frame) => !frame.uri.toString().startsWith('package:stack_trace'),
      ) ??
      relevantLines.firstOrNull;
  return bestGuess;
}
