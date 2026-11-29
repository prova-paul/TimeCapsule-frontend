import 'app_theme.dart';

/// The one breakpoints file (NFR-04): < 600 one column, 600–1023 two, ≥ 1024 three or four.
const compactMax = 600.0;
const expandedMin = 1024.0;
const wideMin = 1280.0;

int columnsFor(double width) => width < compactMax
    ? 1
    : width < expandedMin
        ? 2
        : width < wideMin
            ? 3
            : 4;

double screenPaddingFor(double width) => width < compactMax
    ? AppSpacing.lg
    : width < expandedMin
        ? AppSpacing.xl
        : AppSpacing.xxl;
