import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/character_counter.dart';
import '../domain/ai_repository.dart';
import '../providers.dart';

/// The latest Generation, or null before the first one. A suggestion only: nothing is saved here.
class AssistantController extends AsyncNotifier<Generation?> {
  @override
  Future<Generation?> build() async => null;

  Future<void> generate(GenerationInput input) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(aiRepositoryProvider).generate(input));
  }
}

final assistantControllerProvider = AsyncNotifierProvider.autoDispose<AssistantController, Generation?>(AssistantController.new);

/// Pops with the chosen text, or null when the user writes it themself.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _description = TextEditingController();
  final _recipient = TextEditingController();
  final _occasion = TextEditingController();
  var _tone = Tone.emotional;

  @override
  void dispose() {
    _description.dispose();
    _recipient.dispose();
    _occasion.dispose();
    super.dispose();
  }

  void _generate() {
    if (_description.text.trim().isEmpty) return;
    ref.read(assistantControllerProvider.notifier).generate(GenerationInput(
          description: _description.text.trim(),
          tone: _tone,
          recipient: _recipient.text.trim(),
          occasion: _occasion.text.trim(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = ref.watch(assistantControllerProvider);
    final generation = state.value;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  Semantics(header: true, child: Text('Write with AI', style: text.headlineMedium)),
                  Text('Let us help you express your feelings for the future you.', style: text.bodyMedium!.copyWith(color: AppColors.textSecondary)),
                  ValueListenableBuilder(
                    valueListenable: _description,
                    builder: (context, value, _) => TextField(
                      controller: _description,
                      maxLength: 1000,
                      minLines: 3,
                      maxLines: null,
                      decoration: InputDecoration(
                        labelText: 'What do you want to say?',
                        counter: CharacterCounter(length: value.text.length, max: 1000),
                      ),
                    ),
                  ),
                  Text('Choose a tone', style: text.labelMedium),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final t in Tone.values) ChoiceChip(label: Text(t.label), selected: _tone == t, onSelected: (_) => setState(() => _tone = t)),
                    ],
                  ),
                  TextField(controller: _recipient, maxLength: 100, decoration: const InputDecoration(labelText: 'Recipient (optional)')),
                  TextField(controller: _occasion, maxLength: 100, decoration: const InputDecoration(labelText: 'Occasion (optional)')),
                  if (state.isLoading) const LinearProgressIndicator(),
                  if (state.error case final error?) Semantics(liveRegion: true, child: Text(messageFor(error), style: text.bodyMedium!.copyWith(color: AppColors.error))),
                  if (generation != null) ...[
                    // A letter-style preview, as on the board.
                    DecoratedBox(
                      decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)), boxShadow: AppShadows.card),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(spacing: AppSpacing.md, children: [
                          Text('Your message preview', style: text.labelMedium),
                          Text(generation.text, textAlign: TextAlign.center, style: messageTextStyle.copyWith(fontStyle: FontStyle.italic)),
                        ]),
                      ),
                    ),
                    Text('${generation.remainingToday} left today', style: text.labelMedium),
                  ],
                  if (generation == null)
                    FilledButton.icon(
                      onPressed: state.isLoading ? null : _generate,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Generate message'),
                    ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.center,
                    children: [
                      if (generation != null) ...[
                        FilledButton(onPressed: () => context.pop(generation.text), child: const Text('Use this message')),
                        TextButton(onPressed: state.isLoading ? null : _generate, child: const Text('Regenerate')),
                      ],
                      TextButton(onPressed: () => context.pop(), child: const Text('Write it myself')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
