import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/character_counter.dart';
import '../../../core/widgets/page_header.dart';
import '../domain/ai_repository.dart';
import '../providers.dart';

/// The latest Generation, or null before the first one. A suggestion only: nothing is saved here.
class AssistantController extends AsyncNotifier<Generation?> {
  @override
  FutureOr<Generation?> build() => null; // synchronous: the screen opens ready, not loading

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

  /// A label above its field; the field keeps the label as its accessible name.
  Widget _field(String label, TextEditingController c, int max, {int? lines}) => LabeledField(
        label: label,
        child: ValueListenableBuilder(
          valueListenable: c,
          builder: (context, value, _) => Semantics(
            label: label,
            child: TextField(
              controller: c,
              maxLength: max,
              minLines: lines,
              maxLines: lines == null ? 1 : null,
              decoration: InputDecoration(counter: CharacterCounter(length: value.text.length, max: max, reserveLine: lines != null)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = ref.watch(assistantControllerProvider);
    final generation = state.value;
    // The demo's `.preview` card.
    Widget preview(String label, Widget body) => AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            Text(label, textAlign: TextAlign.center, style: text.labelSmall!.copyWith(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
            body,
          ]),
        );
    final italic = messageTextStyle.copyWith(fontStyle: FontStyle.italic, fontSize: 16, height: 26 / 16, color: AppColors.heading);
    final lines = generation?.text.split('\n');
    return Scaffold(
      body: Column(children: [
        PageHeader(
          title: const Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: [
            Text('Write with AI'),
            AppIcon(AppIcons.sparkle, size: 20, color: AppColors.primary),
          ]),
          onBack: () => context.pop(),
          backLabel: 'Back to the editor',
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xxl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [
                    Text('Let us help you express your feelings for the future you.', style: text.bodyLarge!.copyWith(color: AppColors.textSecondary)),
                    _field('What do you want to say?', _description, 1000, lines: 4),
                    Semantics(
                      container: true,
                      label: 'Choose a tone',
                      child: LabeledField(
                        label: 'Choose a tone',
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final t in Tone.values) ChoiceChip(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, label: Text(t.label), selected: _tone == t, onSelected: (_) => setState(() => _tone = t)),
                          ],
                        ),
                      ),
                    ),
                    _field('Recipient (optional)', _recipient, 100),
                    _field('Occasion (optional)', _occasion, 100),
                    if (state.isLoading)
                      preview(
                        'Finding the right words…',
                        // The demo's shimmer, without the motion.
                        ExcludeSemantics(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
                            for (final w in const [1.0, .85, .6])
                              FractionallySizedBox(
                                widthFactor: w,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.all(Radius.circular(7))),
                                  child: SizedBox(height: 14),
                                ),
                              ),
                          ]),
                        ),
                      ),
                    if (state.error case final error?) Semantics(liveRegion: true, child: Text(messageFor(error), style: text.bodyMedium!.copyWith(color: AppColors.error))),
                    if (generation != null && !state.isLoading)
                      Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.md, children: [
                        SizedBox(
                          width: double.infinity,
                          child: preview(
                            'Your message preview',
                            Semantics(
                              label: generation.text,
                              excludeSemantics: true,
                              child: Text.rich(
                                TextSpan(children: [
                                  // The salutation reads a little larger, as in the demo.
                                  TextSpan(text: lines!.first, style: italic.copyWith(fontSize: 19)),
                                  if (lines.length > 1) TextSpan(text: '\n${lines.skip(1).join('\n').trim()}'),
                                  heartSpan(16),
                                ]),
                                textAlign: TextAlign.center,
                                style: italic,
                              ),
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: const ShapeDecoration(color: AppColors.secondary, shape: StadiumBorder()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppSpacing.xs),
                            child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                              const AppIcon(AppIcons.sparkle, size: 14, color: AppColors.textSecondary),
                              Text('${generation.remainingToday} left today', style: text.labelMedium),
                            ]),
                          ),
                        ),
                      ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpacing.sm, children: [
                      if (generation == null)
                        FilledButton.icon(
                          style: AppButtonStyles.large,
                          onPressed: state.isLoading ? null : _generate,
                          icon: const AppIcon(AppIcons.sparkle, size: 20),
                          label: const Text('Generate message'),
                        )
                      else ...[
                        FilledButton(onPressed: state.isLoading ? null : () => context.pop(generation.text), child: const Text('Use this message')),
                        FilledButton.icon(
                          style: AppButtonStyles.secondary,
                          onPressed: state.isLoading ? null : _generate,
                          icon: const AppIcon(AppIcons.sparkle, size: 18),
                          label: const Text('Regenerate'),
                        ),
                      ],
                      Center(child: TextButton(onPressed: () => context.pop(), child: const Text('Write it myself'))),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
