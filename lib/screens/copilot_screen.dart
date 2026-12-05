import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/copilot_service.dart';
import '../widgets/app_widgets.dart';

class CopilotScreen extends StatefulWidget {
  const CopilotScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends State<CopilotScreen> {
  final controller = TextEditingController();
  final service = CopilotService();

  final messages = <({bool user, String text})>[
    (
      user: false,
      text:
          'Ask me about today’s sales, profit, unpaid customers or suppliers. I can also help you think through sourcing.',
    ),
  ];

  void send([String? preset]) {
    final text = (preset ?? controller.text).trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add((user: true, text: text));
      messages.add((user: false, text: service.reply(text, widget.state)));
    });
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  children: [
                    const AppTopBar(
                      title: 'RongaBiz Copilot',
                      subtitle: 'A cleaner assistant experience with quick prompts and better message spacing.',
                    ),
                    const SizedBox(height: 16),
                    const AppHeaderCard(
                      eyebrow: 'BUSINESS ASSISTANT',
                      title: 'Ask about sales\nprofit and sourcing.',
                      subtitle: 'Use quick prompts or type your own question. The UI is now styled like a product feature, not a prototype.',
                      icon: Icons.smart_toy_outlined,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isUser = message.user;
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 340),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isUser ? BizColors.blue : Colors.white.withOpacity(.96),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isUser ? 20 : 8),
                            bottomRight: Radius.circular(isUser ? 8 : 20),
                          ),
                          border: isUser ? null : Border.all(color: BizColors.line),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x080B1728),
                              blurRadius: 20,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: isUser ? Colors.white : BizColors.navy,
                            height: 1.45,
                            fontWeight: isUser ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _PromptChip(
                      text: 'Today’s brief',
                      onTap: () => send('Give me today’s business brief'),
                    ),
                    _PromptChip(
                      text: 'Who owes me?',
                      onTap: () => send('Who owes me money?'),
                    ),
                    _PromptChip(
                      text: 'Find supplier',
                      onTap: () => send('Find me a packaging supplier near Chitungwiza'),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          onSubmitted: (_) => send(),
                          decoration: const InputDecoration(
                            hintText: 'Ask about your business...',
                            prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        onPressed: send,
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromptChip extends StatelessWidget {
  const _PromptChip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ActionChip(
        label: Text(text),
        onPressed: onTap,
      ),
    );
  }
}
