import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

import '../../../../../core/theming/app_colors_extension.dart';
import '../../../../../core/theming/font_styles.dart';
import '../../../../../core/widgets/pickers/app_picker_sheets.dart';
import '../../../domain/entities/task_entity.dart';

typedef CreateTaskCallback = Future<bool> Function({
  required String title,
  required String description,
  required String team,
  required DateTime dueAt,
  required TaskPriority priority,
  required List<int> assigneeIds,
  String? teamId,
});

class TaskCreateSheet extends StatefulWidget {
  const TaskCreateSheet({required this.onCreate, super.key});

  final CreateTaskCallback onCreate;

  @override
  State<TaskCreateSheet> createState() => _TaskCreateSheetState();
}

class _TaskCreateSheetState extends State<TaskCreateSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _teamController = TextEditingController();
  final TextEditingController _teamIdController = TextEditingController();
  final TextEditingController _assigneeIdsController = TextEditingController();
  late DateTime _dueAt;
  TaskPriority _priority = TaskPriority.medium;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    final DateTime todayAtFour = DateTime(now.year, now.month, now.day, 16);
    _dueAt = now.isBefore(todayAtFour)
        ? todayAtFour
        : todayAtFour.add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _teamController.dispose();
    _teamIdController.dispose();
    _assigneeIdsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          12.h,
          20.w,
          MediaQuery.viewInsetsOf(context).bottom + 20.h,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 38.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(5.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'tasks.newTask'.tr(),
                  style: FontStyles.sansBold(
                    context,
                    fontSize: 20.sp,
                    color: colors.onBackground,
                  ),
                ),
                SizedBox(height: 16.h),
                _field(
                  label: 'tasks.taskTitle'.tr(),
                  controller: _titleController,
                  maxLength: 255,
                  validator: (String? value) =>
                      value == null || value.trim().isEmpty
                      ? 'tasks.requiredField'.tr()
                      : null,
                ),
                SizedBox(height: 12.h),
                _field(
                  label: 'tasks.description'.tr(),
                  controller: _descriptionController,
                  maxLines: 2,
                  validator: (String? value) =>
                      value == null || value.trim().isEmpty
                      ? 'tasks.requiredField'.tr()
                      : null,
                ),
                SizedBox(height: 12.h),
                _field(label: 'tasks.team'.tr(), controller: _teamController),
                SizedBox(height: 12.h),
                _field(
                  label: 'tasks.teamId'.tr(),
                  controller: _teamIdController,
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final int? parsed = int.tryParse(value.trim());
                    return parsed == null || parsed <= 0
                        ? 'tasks.invalidNumericId'.tr()
                        : null;
                  },
                ),
                SizedBox(height: 12.h),
                _field(
                  label: 'tasks.assigneeIds'.tr(),
                  controller: _assigneeIdsController,
                  validator: _validateAssigneeIds,
                ),
                SizedBox(height: 12.h),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDueDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          'tasks.dueOn'.tr(
                            namedArgs: <String, String>{
                              'date': MaterialLocalizations.of(context)
                                  .formatMediumDate(_dueAt),
                            },
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    OutlinedButton.icon(
                      onPressed: _pickDueTime,
                      icon: const Icon(Icons.access_time_rounded),
                      label: Text(
                        MaterialLocalizations.of(context)
                            .formatTimeOfDay(TimeOfDay.fromDateTime(_dueAt)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DropdownButton<TaskPriority>(
                    value: _priority,
                    underline: const SizedBox.shrink(),
                    items: TaskPriority.values
                        .map(
                          (TaskPriority priority) =>
                              DropdownMenuItem<TaskPriority>(
                                value: priority,
                                child: Text(
                                  'tasks.priority.${priority.name}'.tr(),
                                ),
                              ),
                        )
                        .toList(),
                    onChanged: (TaskPriority? value) {
                      if (value != null) setState(() => _priority = value);
                    },
                  ),
                ),
                SizedBox(height: 14.h),
                SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? SizedBox(
                            width: 20.r,
                            height: 20.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Text('tasks.createTask'.tr()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? Function(String?)? validator,
    int maxLines = 1,
    int? maxLength,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label),
    );
  }

  Future<void> _pickDueDate() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime initialDate = _dueAt.isBefore(today) ? today : _dueAt;
    final DateTime? picked = await AppPickerSheets.showDate(
      context: context,
      firstDate: today,
      lastDate: DateTime(now.year + 5),
      initialDate: initialDate,
    );
    if (picked != null && mounted) {
      setState(() {
        _dueAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dueAt.hour,
          _dueAt.minute,
        );
      });
    }
  }

  Future<void> _pickDueTime() async {
    final TimeOfDay? picked = await AppPickerSheets.showTime(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
      title: 'tasks.dueTime'.tr(),
    );
    if (picked != null && mounted) {
      setState(() {
        _dueAt = DateTime(
          _dueAt.year,
          _dueAt.month,
          _dueAt.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_dueAt.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('tasks.pastDueTimeNotAllowed'.tr())),
      );
      return;
    }
    setState(() => _isSaving = true);
    final bool created = await widget.onCreate(
      title: _titleController.text,
      description: _descriptionController.text,
      team: _teamController.text.trim(),
      dueAt: _dueAt,
      priority: _priority,
      assigneeIds: _parseIds(_assigneeIdsController.text),
      teamId: _teamIdController.text.trim().isEmpty
          ? null
          : _teamIdController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (created) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('tasks.createFailed'.tr())));
    }
  }

  String? _validateAssigneeIds(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'tasks.requiredField'.tr();
    }
    final List<String> tokens = trimmed.split(',');
    for (final String token in tokens) {
      final int? parsed = int.tryParse(token.trim());
      if (parsed == null || parsed <= 0) {
        return 'tasks.invalidAssigneeIds'.tr();
      }
    }
    return null;
  }

  List<int> _parseIds(String value) => value
      .split(',')
      .map((String item) => int.tryParse(item.trim()))
      .whereType<int>()
      .where((int id) => id > 0)
      .toSet()
      .toList();
}
