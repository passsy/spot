// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpFields(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              TextField(
                controller: TextEditingController(text: 'alice@example.com'),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'you@example.com',
                  labelText: 'Email',
                  helperText: 'We never share it',
                ),
              ),
              const TextField(
                obscureText: true,
                maxLength: 20,
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: 'Too short',
                ),
              ),
              const TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Disabled',
                  enabled: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  final email = spot<TextField>().withLabelText('Email');
  final password = spot<TextField>().withLabelText('Password');

  testWidgets('filters text fields', (tester) async {
    await pumpFields(tester);

    spot<TextField>().withText('alice@example.com').existsOnce();
    spot<TextField>().whereText((it) => it.contains('@')).existsOnce();
    spot<TextField>().withHintText('you@example.com').existsOnce();
    spot<TextField>().whereHintText((it) => it.startsWith('you')).existsOnce();
    spot<TextField>().withLabelText('Email').existsOnce();
    spot<TextField>()
        .whereLabelText((it) => it.startsWith('Pass'))
        .existsOnce();
    spot<TextField>().withHelperText('We never share it').existsOnce();
    spot<TextField>()
        .whereHelperText((it) => it.contains('share'))
        .existsOnce();
    spot<TextField>().withErrorText('Too short').existsOnce();
    spot<TextField>().whereErrorText((it) => it.contains('short')).existsOnce();
    spot<TextField>().withEnabled(false).existsOnce().hasLabelText('Disabled');
    spot<TextField>().withEnabled(true).existsExactlyNTimes(2);
    spot<TextField>().withObscured(true).existsOnce().hasMaxLength(20);
    spot<TextField>().withReadOnly(true).existsOnce();
    spot<TextField>().withMaxLength(20).existsOnce();
    spot<TextField>()
        .withKeyboardType(TextInputType.emailAddress)
        .existsOnce()
        .hasLabelText('Email');
    spot<TextField>().withTextInputAction(TextInputAction.next).existsOnce();
  });

  testWidgets('reads text entered without a controller', (tester) async {
    await pumpFields(tester);

    password.existsOnce().hasText('');
    await act.enterText(password, 'hunter2');
    password.existsOnce().hasText('hunter2');
    spot<TextField>().withText('hunter2').existsOnce().isObscured();
  });

  testWidgets('tells whether a field has the focus', (tester) async {
    await pumpFields(tester);

    password.existsOnce().isNotFocused();
    await act.tap(password);
    password.existsOnce().isFocused();
  });

  testWidgets('TextField.enabled overrides the decoration', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Material(
          child: TextField(
            enabled: false,
            decoration: InputDecoration(labelText: 'Off'),
          ),
        ),
      ),
    );

    spot<TextField>().withEnabled(false).existsOnce().isDisabled();
  });

  testWidgets('ignores a field nested in the decoration icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: TextField(
            controller: TextEditingController(text: 'outer'),
            decoration: const InputDecoration(
              icon: SizedBox(width: 50, child: TextField()),
            ),
          ),
        ),
      ),
    );

    spot<TextField>().withText('outer').existsOnce().hasText('outer');
  });

  testWidgets('asserts and reads text field props', (tester) async {
    await pumpFields(tester);

    final emailField = email.existsOnce();
    emailField
        .hasText('alice@example.com')
        .hasTextWhere((it) => it.endsWith('.com'))
        .hasHintText('you@example.com')
        .hasHintTextWhere((it) => it.isNotEmpty())
        .hasLabelText('Email')
        .hasLabelTextWhere((it) => it.equals('Email'))
        .hasHelperText('We never share it')
        .hasHelperTextWhere((it) => it.contains('never'))
        .hasErrorText(null)
        .isEnabled()
        .isNotObscured()
        .isNotReadOnly()
        .hasMaxLength(null)
        .hasKeyboardType(TextInputType.emailAddress)
        .hasTextInputAction(TextInputAction.next);
    expect(emailField.getText(), 'alice@example.com');
    expect(emailField.getHintText(), 'you@example.com');
    expect(emailField.getLabelText(), 'Email');
    expect(emailField.getHelperText(), 'We never share it');
    expect(emailField.getErrorText(), isNull);
    expect(emailField.getMaxLength(), isNull);
    expect(emailField.getKeyboardType(), TextInputType.emailAddress);
    expect(emailField.getTextInputAction(), TextInputAction.next);

    final passwordField = password.existsOnce();
    passwordField
        .hasErrorText('Too short')
        .hasErrorTextWhere((it) => it.startsWith('Too'))
        .isObscured()
        .hasMaxLength(20)
        .hasKeyboardType(TextInputType.text)
        .hasTextInputAction(null);
    expect(passwordField.getErrorText(), 'Too short');
    expect(passwordField.getMaxLength(), 20);

    spot<TextField>()
        .withLabelText('Disabled')
        .existsOnce()
        .isDisabled()
        .isReadOnly();
  });

  testWidgets('reads the validation error of a TextFormField', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Form(
            key: formKey,
            child: TextFormField(
              validator: (value) => value!.isEmpty ? 'Required' : null,
            ),
          ),
        ),
      ),
    );

    spot<TextFormField>().spot<TextField>().existsOnce().hasErrorText(null);
    formKey.currentState!.validate();
    await tester.pump();
    spot<TextFormField>().spot<TextField>().existsOnce().hasErrorText(
      'Required',
    );
  });

  testWidgets('names the text in the failure', (tester) async {
    await pumpFields(tester);

    expect(
      () => email.existsOnce().hasText('bob@example.com'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: Element of TextField with prop 'text' "
              "that: equals 'bob@example.com', actual: 'alice@example.com'",
        ),
      ),
    );
  });
}
