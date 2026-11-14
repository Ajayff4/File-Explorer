import 'package:flutter/material.dart';

Future<String?> showNewFileDialog({
  required BuildContext context,
  required String defaultName,
  String title = 'New file',
  bool showTypePresets = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return NewFileDialog(
        defaultName: defaultName,
        title: title,
        showTypePresets: showTypePresets,
      );
    },
  );
}

class NewFileDialog extends StatefulWidget {
  const NewFileDialog({
    required this.defaultName,
    this.title = 'New file',
    this.showTypePresets = false,
    super.key,
  });

  final String defaultName;
  final String title;
  final bool showTypePresets;

  @override
  State<NewFileDialog> createState() => _NewFileDialogState();
}

class _NewFileDialogState extends State<NewFileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.defaultName);
    if (widget.showTypePresets) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Enter a file name';
    }
    if (name == '.' || name == '..') {
      return 'Invalid file name';
    }
    if (RegExp(r'[\\/]').hasMatch(name)) {
      return 'Name cannot contain / or \\';
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  void _applyExtension(String extension) {
    final current = _controller.text.trim();
    final dot = current.lastIndexOf('.');
    final base = dot > 0 ? current.substring(0, dot).trim() : current;
    final next = '${base.isEmpty ? 'untitled' : base}$extension';
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _controller,
              autofocus: true,
              validator: _validateName,
              decoration: const InputDecoration(
                labelText: 'File name',
                hintText: 'Enter file name',
                helperText: 'Any extension works — .tsx, .ts, .js, .py…',
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (widget.showTypePresets) ...[
              const SizedBox(height: 16),
              Text(
                'Common text types',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final extension in _textFileExtensions)
                    ActionChip(
                      label: Text(extension),
                      onPressed: () => _applyExtension(extension),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Create'),
        ),
      ],
    );
  }
}

const _textFileExtensions = [
  '.txt',
  '.md',
  '.tsx',
  '.ts',
  '.js',
  '.jsx',
  '.py',
  '.json',
  '.html',
  '.css',
  '.sql',
  '.sh',
];
