import 'package:material_ui/material_ui.dart';

class AdminAsyncBuilder<T> extends StatelessWidget {
  const AdminAsyncBuilder({
    required this.future,
    required this.builder,
    super.key,
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load data: ${snapshot.error}'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final value = snapshot.data;
        if (value == null) {
          return const Center(child: Text('No data available.'));
        }
        return builder(context, value);
      },
    );
  }
}
