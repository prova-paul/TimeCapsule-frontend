import 'package:flutter/material.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(header: true, child: Text('TimeCapsule', style: Theme.of(context).textTheme.displaySmall)),
      ),
    );
  }
}
