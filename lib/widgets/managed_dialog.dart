import 'package:material_ui/material_ui.dart';

/// Hosts a dialog and disposes its [controllers] only after the dialog route
/// finishes popping and the widget is unmounted.
class ManagedDialog extends StatefulWidget {
  const ManagedDialog({
    super.key,
    required this.controllers,
    required this.builder,
  });

  final List<TextEditingController> controllers;
  final WidgetBuilder builder;

  @override
  State<ManagedDialog> createState() => _ManagedDialogState();
}

class _ManagedDialogState extends State<ManagedDialog> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
