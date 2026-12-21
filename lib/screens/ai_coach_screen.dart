import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../services/ai_coach_service.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final TextEditingController _inputController = TextEditingController();
  final AiCoachService _coachService = AiCoachService();
  final SpeechToText _speech = SpeechToText();

  bool _isReplying = false;
  bool _isListening = false;

  final List<_CoachMessage> _messages = [
    const _CoachMessage(
      isUser: false,
      text:
          'Hi! Ask me about your spending pace, remaining budget, or split balances.',
    ),
  ];

  static const _prompts = [
    'Analyze my week',
    'Can I afford a trip?',
    'Spot recurring leaks',
  ];

  @override
  void dispose() {
    _speech.stop();
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _configureApiKey() async {
    final controller = TextEditingController(text: _coachService.activeApiKey);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('Gemini API Key'),
          content: TextField(
            controller: controller,
            obscureText: true,
            decoration: const InputDecoration(
              hintText: 'Paste your Gemini API key',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != null && mounted) {
      setState(() => _coachService.setApiKey(saved));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _coachService.hasApiKey
                ? 'Gemini AI connected'
                : 'Cleared Gemini API key',
          ),
        ),
      );
    }
  }

  Future<void> _toggleVoice() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListening = false);
        },
      );

      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Speech recognition unavailable on this device'),
          ),
        );
        return;
      }

      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _inputController.text = result.recognizedWords;
          });
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            setState(() => _isListening = false);
            _send(result.recognizedWords);
          }
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start microphone')),
        );
      }
    }
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty || _isReplying) return;

    _inputController.clear();
    setState(() {
      _messages.add(_CoachMessage(isUser: true, text: text));
      _isReplying = true;
    });

    final reply = await _coachService.ask(
      prompt: text,
      appState: widget.appState,
    );
    if (!mounted) return;
    setState(() {
      _messages.add(_CoachMessage(isUser: false, text: reply));
      _isReplying = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text('Veloce AI Coach'),
            Text(
              _coachService.hasApiKey ? 'Gemini Live' : 'Online · Local Mode',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).primaryText,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Configure Gemini API Key',
            onPressed: _configureApiKey,
            icon: Icon(
              _coachService.hasApiKey
                  ? Icons.key_rounded
                  : Icons.key_off_outlined,
              color: _coachService.hasApiKey
                  ? VelocePalette.of(context).primaryText
                  : VelocePalette.of(context).onSurfaceVariant,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _prompts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) => ActionChip(
                      onPressed: () => _send(_prompts[index]),
                      label: Text(_prompts[index]),
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isReplying ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'Thinking...',
                              style: TextStyle(
                                fontSize: 13,
                                color: VelocePalette.of(context).primaryText,
                              ),
                            ),
                          ),
                        );
                      }
                      final msg = _messages[index];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            borderRadius: 18,
                            backgroundColor: msg.isUser
                                ? VeloceColors.electricMint
                                    .withValues(alpha: 0.16)
                                : VelocePalette.of(context).surfaceLow,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.text,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.4,
                                    color: VelocePalette.of(context).onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: _toggleVoice,
                        icon: Icon(
                          _isListening
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: _isListening
                              ? VeloceColors.coral
                              : VelocePalette.of(context).surfaceHigh,
                          foregroundColor: _isListening
                              ? Colors.white
                              : VelocePalette.of(context).primaryText,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: _isListening
                                ? 'Listening...'
                                : 'Ask Veloce Coach...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _isReplying ? null : () => _send(),
                        icon: Icon(Icons.arrow_upward_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: VeloceColors.electricMint,
                          foregroundColor: VeloceColors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoachMessage {
  const _CoachMessage({
    required this.isUser,
    required this.text,
  });

  final bool isUser;
  final String text;
}
