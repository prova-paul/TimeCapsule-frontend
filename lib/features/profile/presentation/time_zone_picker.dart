import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Searchable list of IANA zones; returns the chosen one.
Future<String?> pickTimeZone(BuildContext context, List<String> zones) => showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
          child: _ZoneSearch(zones: zones),
        ),
      ),
    );

class _ZoneSearch extends StatefulWidget {
  const _ZoneSearch({required this.zones});

  final List<String> zones;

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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Search time zones'),
            onChanged: (v) => setState(() => _query = v),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (context, i) => ListTile(title: Text(matches[i]), onTap: () => Navigator.pop(context, matches[i])),
            ),
          ),
        ],
      ),
    );
  }
}
