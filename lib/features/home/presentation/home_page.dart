import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('FloraSense')),
      body: Center(
        child: Text(
          'Welcome to FloraSense',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
