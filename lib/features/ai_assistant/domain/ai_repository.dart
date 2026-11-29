enum Tone {
  emotional('Emotional'),
  motivational('Motivational'),
  friendly('Friendly'),
  inspirational('Inspirational');

  const Tone(this.label);
  final String label;
}

/// The only things sent to the AI; never the Draft's own content.
class GenerationInput {
  const GenerationInput({required this.description, required this.tone, this.recipient, this.occasion});

  final String description;
  final Tone tone;
  final String? recipient;
  final String? occasion;
}

class Generation {
  const Generation({required this.text, required this.remainingToday});

  final String text;
  final int remainingToday;
}

/// Failures are thrown as `AppError` (AI_LIMIT_REACHED, AI_UNAVAILABLE).
abstract interface class AiRepository {
  Future<Generation> generate(GenerationInput input);
}
