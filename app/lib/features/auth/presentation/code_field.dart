import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Seis casillas con un solo campo encima: así se puede pegar el código, y el
/// lector de pantalla encuentra un campo y no seis.
class CodeField extends StatelessWidget {
  const CodeField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  static const length = 6;

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final code = controller.text;
    return Stack(
      children: [
        ExcludeSemantics(
          child: Row(
            spacing: 8,
            children: [
              for (var i = 0; i < length; i++)
                Expanded(
                  child: _Box(
                    digit: i < code.length ? code[i] : '',
                    isNext: focusNode.hasFocus && i == code.length,
                    hasError: hasError,
                  ),
                ),
            ],
          ),
        ),
        Positioned.fill(
          child: Semantics(
            label: label,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: (value) {
                onChanged(value);
                if (value.length == length) onSubmitted();
              },
              expands: true,
              maxLines: null,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(length),
              ],
              onSubmitted: (_) => onSubmitted(),
              // Las cifras se ven en las casillas.
              showCursor: false,
              style: const TextStyle(color: Colors.transparent),
              decoration: const InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.digit,
    required this.isNext,
    required this.hasError,
  });

  final String digit;
  final bool isNext;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strong = isNext || hasError;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: digit.isEmpty ? colors.surface : colors.primaryContainer,
        border: Border.all(
          color: hasError
              ? colors.error
              : isNext
              ? colors.primary
              : colors.outline,
          width: strong ? 2 : 1,
        ),
      ),
      child: FittedBox(
        child: Text(
          digit,
          style: TextStyle(
            fontFamily: 'Baloo 2',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: digit.isEmpty ? colors.onSurface : colors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
