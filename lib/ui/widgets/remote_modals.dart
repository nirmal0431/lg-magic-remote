import 'package:material_ui/material_ui.dart';

import '../../state/remote_controller.dart';
import '../theme.dart';

/// Bottom sheet for switching HDMI / External Inputs (triggered by the INPUT key).
class InputsSheet extends StatefulWidget {
  const InputsSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<InputsSheet> createState() => _InputsSheetState();
}

class _InputsSheetState extends State<InputsSheet> {
  @override
  void initState() {
    super.initState();
    widget.controller.refreshExternalInputs();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final inputs = widget.controller.externalInputs;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: RemoteColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'Inputs & Home Hub',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: RemoteColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        widget.controller.pressButton('INPUT');
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.input_rounded, size: 16),
                      label: const Text('TV Input Menu'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (inputs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No external HDMI inputs reported yet. Tap "TV Input Menu" above to open the on-screen selector.',
                      style: TextStyle(
                        fontSize: 13,
                        color: RemoteColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ...inputs.map(
                    (input) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () {
                          widget.controller.switchInput(input.id);
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: RemoteColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: RemoteColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.settings_input_hdmi_rounded,
                                size: 20,
                                color: input.connected
                                    ? RemoteColors.connected
                                    : RemoteColors.textMuted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  input.label,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: RemoteColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (input.connected)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: RemoteColors.connected
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Active',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: RemoteColors.connected,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet for 0-9 number pad, media playback, and LG color keys
/// (triggered by the `123 / •••` physical remote button).
class NumberAndMediaSheet extends StatelessWidget {
  const NumberAndMediaSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: RemoteColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '123 · Playback & Extra Keys',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: RemoteColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            // 1-9 + 0 Number Grid
            for (final row in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ]) ...[
              Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    Expanded(
                      child: _PadButton(
                        label: row[i],
                        onTap: () => controller.pressButton(row[i]),
                      ),
                    ),
                    if (i < 2) const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: _PadButton(
                    label: 'INFO',
                    small: true,
                    onTap: () => controller.pressButton('INFO'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PadButton(
                    label: '0',
                    onTap: () => controller.pressButton('0'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PadButton(
                    label: 'CC / AD',
                    small: true,
                    onTap: () => controller.pressButton('CC'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Media Playback Bar
            Row(
              children: [
                _MediaIconBtn(
                  icon: Icons.fast_rewind_rounded,
                  onTap: () => controller.pressButton('REWIND'),
                ),
                const SizedBox(width: 8),
                _MediaIconBtn(
                  icon: Icons.play_arrow_rounded,
                  onTap: () => controller.pressButton('PLAY'),
                ),
                const SizedBox(width: 8),
                _MediaIconBtn(
                  icon: Icons.pause_rounded,
                  onTap: () => controller.pressButton('PAUSE'),
                ),
                const SizedBox(width: 8),
                _MediaIconBtn(
                  icon: Icons.stop_rounded,
                  onTap: () => controller.pressButton('STOP'),
                ),
                const SizedBox(width: 8),
                _MediaIconBtn(
                  icon: Icons.fast_forward_rounded,
                  onTap: () => controller.pressButton('FASTFORWARD'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Classic LG Red / Green / Yellow / Blue Color Keys
            Row(
              children: [
                _ColorKeyDot(
                  color: const Color(0xFFE53935),
                  onTap: () => controller.pressButton('RED'),
                ),
                const SizedBox(width: 10),
                _ColorKeyDot(
                  color: const Color(0xFF43A047),
                  onTap: () => controller.pressButton('GREEN'),
                ),
                const SizedBox(width: 10),
                _ColorKeyDot(
                  color: const Color(0xFFFDD835),
                  onTap: () => controller.pressButton('YELLOW'),
                ),
                const SizedBox(width: 10),
                _ColorKeyDot(
                  color: const Color(0xFF1E88E5),
                  onTap: () => controller.pressButton('BLUE'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Phone keyboard modal for typing directly into TV search bars (triggered by AI key).
class KeyboardSearchSheet extends StatefulWidget {
  const KeyboardSearchSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<KeyboardSearchSheet> createState() => _KeyboardSearchSheetState();
}

class _KeyboardSearchSheetState extends State<KeyboardSearchSheet> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _sendText({bool submitEnter = false}) async {
    final text = _textController.text;
    if (text.isNotEmpty) {
      await widget.controller.sendKeyboardText(text);
      _textController.clear();
    }
    if (submitEnter) {
      await widget.controller.sendKeyboardEnter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: RemoteColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'TV Keyboard & Search',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: RemoteColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Open any search box on your LG TV (YouTube, Netflix, Prime) and type directly from your phone.',
                style: TextStyle(
                  fontSize: 12,
                  color: RemoteColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('tv_keyboard_field'),
                      controller: _textController,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _sendText(submitEnter: true),
                      style: const TextStyle(color: RemoteColors.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Type text for TV...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const Key('tv_keyboard_send_btn'),
                      onPressed: () => _sendText(submitEnter: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: RemoteColors.textPrimary,
                        foregroundColor: RemoteColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Send',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => widget.controller.deleteKeyboardCharacters(1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RemoteColors.textPrimary,
                        side: const BorderSide(color: RemoteColors.border),
                      ),
                      icon: const Icon(Icons.backspace_outlined, size: 16),
                      label: const Text('Backspace'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.controller.sendKeyboardEnter,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RemoteColors.textPrimary,
                        side: const BorderSide(color: RemoteColors.border),
                      ),
                      icon: const Icon(Icons.keyboard_return_rounded, size: 16),
                      label: const Text('Enter / Search'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    required this.label,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RemoteColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RemoteColors.borderSubtle),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: small ? 12 : 17,
              fontWeight: FontWeight.w600,
              color: RemoteColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaIconBtn extends StatelessWidget {
  const _MediaIconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: RemoteColors.background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RemoteColors.borderSubtle),
            ),
            child: Icon(icon, size: 20, color: RemoteColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _ColorKeyDot extends StatelessWidget {
  const _ColorKeyDot({required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 28,
          decoration: BoxDecoration(
            color: RemoteColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: RemoteColors.borderSubtle),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 24,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }
}
