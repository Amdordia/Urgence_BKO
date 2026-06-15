import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/theme.dart';
import '../services/ai_service.dart';

class SosAssistantView extends StatefulWidget {
  const SosAssistantView({super.key});

  @override
  State<SosAssistantView> createState() => _SosAssistantViewState();
}

class _SosAssistantViewState extends State<SosAssistantView>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  bool _isCritical = false;

  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _speechEnabled = false;
  bool _isListening = false;
  bool _isMuted = false;

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _initTts();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    // Message de bienvenue
    _messages.add({
      'sender': 'ai',
      'text':
          'Bonjour. Je suis votre assistant SOS. Décrivez votre urgence médicale, je vous guide pas à pas.',
    });
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize();
    setState(() {});
  }

  void _initTts() async {
    await _flutterTts.setLanguage('fr-FR');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  void _startListening() async {
    HapticFeedback.mediumImpact();
    await _speechToText.listen(onResult: _onSpeechResult, localeId: 'fr_FR');
    setState(() => _isListening = true);
  }

  void _stopListening() async {
    await _speechToText.stop();
    setState(() => _isListening = false);
    if (_controller.text.isNotEmpty) _sendMessage();
  }

  void _onSpeechResult(result) {
    setState(() => _controller.text = result.recognizedWords);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    _pulseController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.lightImpact();
    setState(() {
      _messages.add({'sender': 'user', 'text': text});
      _isLoading = true;
      _isCritical = false;
    });

    _controller.clear();
    _scrollToBottom();

    final response = await AiService.instance.getEmergencyGuidance(text);

    final criticalFlag = response.contains('[CRITICAL]');
    final cleanResponse = response.replaceAll('[CRITICAL]', '').trim();

    if (criticalFlag) HapticFeedback.heavyImpact();

    setState(() {
      _messages.add({'sender': 'ai', 'text': cleanResponse});
      _isCritical = criticalFlag;
      _isLoading = false;
    });

    _scrollToBottom();

    if (!_isMuted) {
      final spokenResponse = cleanResponse.replaceAll(RegExp(r'[*#]'), '');
      await _flutterTts.speak(spokenResponse);
    }
  }

  Future<void> _callEmergency() async {
    HapticFeedback.heavyImpact();
    final Uri launchUri = Uri(scheme: 'tel', path: '80001115');
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: _isLoading ? Colors.orange : AppTheme.primaryBlueGreen,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isLoading ? Colors.orange : AppTheme.primaryBlueGreen)
                        .withOpacity(0.6),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Assistant SOS',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                Text(
                  _isLoading ? 'En train de réfléchir...' : 'Prêt à vous aider',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isMuted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
              color: _isMuted ? Colors.white38 : AppTheme.primaryBlueGreen,
            ),
            tooltip: _isMuted ? 'Activer le son' : 'Couper le son',
            onPressed: () {
              HapticFeedback.lightImpact();
              setState(() {
                _isMuted = !_isMuted;
                if (_isMuted) _flutterTts.stop();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Zone de chat
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['sender'] == 'user';

                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12.0),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.78),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 12.0),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppTheme.primaryBlueGreen.withOpacity(0.85)
                          : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(18).copyWith(
                        bottomRight: isUser ? const Radius.circular(4) : null,
                        bottomLeft: !isUser ? const Radius.circular(4) : null,
                      ),
                      border: isUser
                          ? null
                          : Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Text(
                      message['text'] ?? '',
                      style: TextStyle(
                          color: isUser ? Colors.white : Colors.white.withOpacity(0.9),
                          fontSize: 15,
                          height: 1.5),
                    ),
                  ),
                )
                    .animate()
                    .fade(duration: 300.ms)
                    .slideY(begin: 0.1, curve: Curves.easeOut);
              },
            ),
          ),

          // Indicateur de chargement
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primaryBlueGreen),
                        ),
                        const SizedBox(width: 10),
                        const Text('Analyse en cours...',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Bouton d'urgence critique (clignotant)
          if (_isCritical)
            FadeTransition(
              opacity: _pulseController,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _callEmergency,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.secondaryRed,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 8,
                      shadowColor: AppTheme.secondaryRed.withOpacity(0.5),
                    ),
                    icon: const Icon(Icons.warning_amber_rounded,
                        size: 24, color: Colors.white),
                    label: const Text('APPELER LES SECOURS — 80001115',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5)),
                  ),
                ),
              ),
            ),

          // Barre de saisie
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: const Color(0xFF111111),
              border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Bouton micro
                  GestureDetector(
                    onTapDown: (_) => _startListening(),
                    onTapUp: (_) => _stopListening(),
                    onTapCancel: () => _stopListening(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _isListening
                            ? AppTheme.secondaryRed.withOpacity(0.2)
                            : Colors.white.withOpacity(0.06),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _isListening
                              ? AppTheme.secondaryRed
                              : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        color: _isListening
                            ? AppTheme.secondaryRed
                            : (_speechEnabled ? Colors.white54 : Colors.white24),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Champ de texte
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Décrivez votre urgence...',
                        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.05),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Bouton envoyer
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlueGreen,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryBlueGreen.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
