import 'package:flutter/material.dart';

import 'app_icon.dart';

/// Password input with an eye toggle instead of a confirm field (C-10).
/// The label shows as the placeholder (the demo's `.pw`), so the field keeps its accessible name after typing.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
    this.lockIcon = true,
    this.labelAbove = false,
  });

  final TextEditingController controller;
  final String label;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;

  /// The leading lock of the auth pages' `.with-icon`; Profile's labelled fields have none.
  final bool lockIcon;

  /// The visible label sits above the field (a `LabeledField`): no placeholder, the label stays the accessible name.
  final bool labelAbove;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  var _hidden = true;

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.labelAbove ? widget.label : null,
    child: TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.labelAbove ? null : widget.label,
        labelStyle: Theme.of(context).inputDecorationTheme.hintStyle,
        prefixIcon: widget.lockIcon ? const Padding(padding: EdgeInsetsDirectional.only(start: 15, end: 7), child: AppIcon(AppIcons.lock, size: 20)) : null,
        prefixIconConstraints: const BoxConstraints(minHeight: 20),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: AppIcon(_hidden ? AppIcons.eye : AppIcons.eyeOff, size: 20),
        ),
      ),
    ),
  );
}
