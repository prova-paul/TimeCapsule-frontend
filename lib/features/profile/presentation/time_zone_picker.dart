import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';

/// The demo's `#tz-sheet`: a bottom sheet with a searchable list of IANA zones; returns the chosen one.
Future<String?> pickTimeZone(BuildContext context, List<String> zones, {String? selected}) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: _ZoneSearch(zones: zones, selected: selected),
    ),
  ),
);

class _ZoneSearch extends StatefulWidget {
  const _ZoneSearch({required this.zones, this.selected});

  final List<String> zones;
  final String? selected;

  @override
  State<_ZoneSearch> createState() => _ZoneSearchState();
}

class _ZoneSearchState extends State<_ZoneSearch> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase().replaceAll(' ', '_');
    final matches = widget.zones.where((z) => z.toLowerCase().contains(q)).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Home time zone', style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Search time zones',
              prefixIcon: Center(widthFactor: 1, child: AppIcon(AppIcons.search, size: 20, color: AppColors.textSecondary)),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppSpacing.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: matches.length,
              itemBuilder: (context, i) {
                final zone = matches[i];
                final on = zone == widget.selected;
                final color = on ? AppColors.primaryStrong : AppColors.text;
                return Semantics(
                  selected: on,
                  button: true,
                  child: Material(
                    color: on ? AppColors.secondary : Colors.transparent,
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                    child: InkWell(
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                      onTap: () => Navigator.pop(context, zone),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                zone,
                                style: TextStyle(fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w500, color: color),
                              ),
                            ),
                            if (on) AppIcon(AppIcons.check, size: 18, color: color),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
