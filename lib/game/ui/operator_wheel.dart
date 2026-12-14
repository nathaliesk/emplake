import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../engine/token.dart';
import '../state/game_controller.dart';

/// Abre a roda de operadores para a fenda [zone].
///
/// Em cima: o conteúdo da fenda com um cursor. Tocando entre duas peças, o
/// cursor vai para lá e o próximo operador é inserido naquele ponto (dá para
/// colocar algo entre dois parênteses já existentes, por exemplo).
/// Anel interno: operadores binários (+ − × ÷ **).
/// Anel externo: parênteses, raízes, fatorial, módulo, base e teto.
Future<void> showOperatorWheel(BuildContext context, int zone) {
  final l10n = AppLocalizations.of(context);
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: l10n.wheelDone,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (context, _, __) => _OperatorWheel(zone: zone),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: animation,
        child: RotationTransition(
          turns: Tween(begin: -0.12, end: 0.0).animate(curved),
          child: ScaleTransition(scale: curved, child: child),
        ),
      );
    },
  );
}

class _OperatorWheel extends ConsumerStatefulWidget {
  const _OperatorWheel({required this.zone});
  final int zone;

  @override
  ConsumerState<_OperatorWheel> createState() => _OperatorWheelState();
}

class _OperatorWheelState extends ConsumerState<_OperatorWheel> {
  /// Posição onde o próximo operador entra (0 = antes de todos).
  late int _cursor = ref.read(gameProvider).zone(widget.zone).length;

  void _insert(TokenKind kind) {
    ref.read(gameProvider.notifier).insertToken(widget.zone, _cursor, kind);
    setState(() => _cursor++);
  }

  void _backspace() {
    if (_cursor == 0) return;
    ref.read(gameProvider.notifier).removeTokenAt(widget.zone, _cursor - 1);
    setState(() => _cursor--);
  }

  void _clear() {
    ref.read(gameProvider.notifier).clearZone(widget.zone);
    setState(() => _cursor = 0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final game = ref.watch(gameProvider);
    final tokens = game.zone(widget.zone);
    if (_cursor > tokens.length) _cursor = tokens.length;
    final ops = game.level.orderedOperators;
    final inner = ops.where(Token.binaryKinds.contains).toList();
    final outer = ops.where((k) => !Token.binaryKinds.contains(k)).toList();

    final screen = MediaQuery.sizeOf(context);
    final size = math.min(380.0, math.min(screen.width - 32, screen.height - 260));
    final button = (size * 0.15).clamp(38.0, 58.0);

    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SlotEditor(
                tokens: tokens,
                cursor: _cursor,
                onCursor: (i) => setState(() => _cursor = i),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.surfaceContainerHigh,
                        border: Border.all(color: scheme.primary, width: 3),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 24)],
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: 0.62,
                      heightFactor: 0.62,
                      child: DecoratedBox(
                        decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primaryContainer),
                      ),
                    ),
                    // Botão central: apaga o operador antes do cursor.
                    SizedBox(
                      width: button,
                      height: button,
                      child: IconButton.filledTonal(
                        tooltip: l10n.wheelBackspace,
                        onPressed: _cursor == 0 ? null : _backspace,
                        icon: const Icon(Icons.backspace_outlined),
                      ),
                    ),
                    ..._ring(outer, size * 0.40, button, scheme.secondary, scheme.onSecondary),
                    ..._ring(inner, size * 0.205, button, scheme.primary, scheme.onPrimary),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: tokens.isEmpty ? null : _clear,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: Text(l10n.wheelClear),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.check),
                    label: Text(l10n.wheelDone),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Distribui os botões num círculo de raio [radius] em volta do centro.
  List<Widget> _ring(List<TokenKind> kinds, double radius, double button, Color bg, Color fg) {
    return [
      for (var i = 0; i < kinds.length; i++)
        Transform.translate(
          offset: Offset(
            radius * math.cos(-math.pi / 2 + 2 * math.pi * i / kinds.length),
            radius * math.sin(-math.pi / 2 + 2 * math.pi * i / kinds.length),
          ),
          child: SizedBox(
            width: button,
            height: button,
            child: Tooltip(
              message: Token.wheelLabelOf(kinds[i]),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: bg,
                  foregroundColor: fg,
                  shape: const CircleBorder(),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => _insert(kinds[i]),
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      Token.wheelLabelOf(kinds[i]),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

/// Mostra os operadores da fenda com um cursor piscando. Tocar num espaço
/// (ou numa peça) move o cursor para ali.
class _SlotEditor extends StatelessWidget {
  const _SlotEditor({required this.tokens, required this.cursor, required this.onCursor});

  final List<Token> tokens;
  final int cursor;
  final ValueChanged<int> onCursor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    Widget gap(int i) => Semantics(
          button: true,
          label: l10n.wheelCursorHere(i),
          child: InkWell(
            onTap: () => onCursor(i),
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 22,
              height: 52,
              child: Center(
                child: i == cursor
                    ? const _BlinkingCursor()
                    : Container(width: 2, height: 22, color: scheme.outlineVariant),
              ),
            ),
          ),
        );

    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.primary, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.wheelCursorHint, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              gap(0),
              for (var i = 0; i < tokens.length; i++) ...[
                GestureDetector(
                  onTap: () => onCursor(i + 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tokens[i].symbol,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
                gap(i + 1),
              ],
              if (tokens.isEmpty)
                Text(l10n.wheelEmpty, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.outline)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cursor vertical que pisca (animação explícita com AnimationController).
class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.2).animate(_c),
      child: Container(
        width: 4,
        height: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
