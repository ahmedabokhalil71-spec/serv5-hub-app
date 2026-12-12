import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theming/app_colors_extension.dart';
import '../../../../core/theming/font_styles.dart';
import '../../../../core/widgets/feedback/custom_empty_widget.dart';
import '../../../../core/widgets/loading/custom_circle_progress_indicator.dart';
import '../../domain/entities/absence_entity.dart';
import '../manager/absences_cubit.dart';
import '../manager/absences_state.dart';

class AbsencesView extends StatefulWidget {
  const AbsencesView({super.key});

  @override
  State<AbsencesView> createState() => _AbsencesViewState();
}

class _AbsencesViewState extends State<AbsencesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final AbsencesCubit cubit = context.read<AbsencesCubit>();
      if (!cubit.hasAdminAccess) {
        context.go(AppRoutes.home);
        return;
      }
      cubit.load(languageCode: context.locale.languageCode);
    });
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AbsencesCubit, AbsencesState>(
        listenWhen: (AbsencesState previous, AbsencesState current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null &&
            current.absences.isNotEmpty,
        listener: (BuildContext context, AbsencesState state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (BuildContext context, AbsencesState state) {
          final AbsencesCubit cubit = context.read<AbsencesCubit>();
          final AppColorsExtension colors = context.colors;
          return Scaffold(
            backgroundColor: colors.background,
            appBar: AppBar(
              title: Text('attendance.absences.title'.tr()),
              leading: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.home);
                  }
                },
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        OutlinedButton.icon(
                          key: const ValueKey<String>('absences-date-picker'),
                          onPressed: () => _pickDate(context, state, cubit),
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            state.date == null
                                ? 'attendance.absences.selectDate'.tr()
                                : MaterialLocalizations.of(context)
                                      .formatMediumDate(state.date!),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          'attendance.absences.total'.tr(
                            namedArgs: <String, String>{
                              'count': state.totalAbsences.toString(),
                            },
                          ),
                          style: FontStyles.sansSemiBold(
                            context,
                            fontSize: 15.sp,
                            color: colors.onBackground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: _body(context, state, cubit)),
                ],
              ),
            ),
          );
        },
      );

  Widget _body(BuildContext context, AbsencesState state, AbsencesCubit cubit) {
    if (state.isLoading && state.absences.isEmpty) {
      return const Center(child: CustomCircleProgressIndicator());
    }
    if (state.isUnauthorized) {
      return Center(child: Text('attendance.absences.sessionExpired'.tr()));
    }
    if (state.isForbidden) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Text(
            'attendance.absences.forbidden'.tr(),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (state.errorMessage != null && state.absences.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(state.errorMessage!, textAlign: TextAlign.center),
            TextButton(
              onPressed: () =>
                  cubit.load(languageCode: context.locale.languageCode),
              child: Text('attendance.absences.retry'.tr()),
            ),
          ],
        ),
      );
    }
    if (state.absences.isEmpty) {
      return CustomEmptyWidget(
        title: 'attendance.absences.empty'.tr(),
        onRetry: () => cubit.load(languageCode: context.locale.languageCode),
      );
    }
    return RefreshIndicator(
      onRefresh: () => cubit.load(languageCode: context.locale.languageCode),
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 24.h),
        itemCount: state.absences.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => SizedBox(height: 10.h),
        itemBuilder: (BuildContext context, int index) {
          if (index == state.absences.length) {
            return Center(
              child: TextButton(
                key: const ValueKey<String>('absences-load-more'),
                onPressed: state.isLoadingMore
                    ? null
                    : () => cubit.load(
                        languageCode: context.locale.languageCode,
                        reset: false,
                      ),
                child: state.isLoadingMore
                    ? const CustomCircleProgressIndicator()
                    : Text('attendance.absences.loadMore'.tr()),
              ),
            );
          }
          return _AbsenceCard(absence: state.absences[index]);
        },
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    AbsencesState state,
    AbsencesCubit cubit,
  ) async {
    final DateTime today = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: state.date ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 1),
    );
    if (picked != null && context.mounted) {
      await cubit.selectDate(picked, languageCode: context.locale.languageCode);
    }
  }
}

class _AbsenceCard extends StatelessWidget {
  const _AbsenceCard({required this.absence});

  final AbsenceEntity absence;

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final AbsenceEmployeeEntity employee = absence.employee;
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            employee.name,
            style: FontStyles.sansBold(
              context,
              fontSize: 16.sp,
              color: colors.onBackground,
            ),
          ),
          SizedBox(height: 6.h),
          _AbsenceField(
            label: 'attendance.absences.employeeNumber'.tr(),
            value: employee.employeeNumber,
          ),
          _AbsenceField(
            label: 'attendance.absences.role'.tr(),
            value: employee.role,
          ),
          _AbsenceField(
            label: 'attendance.absences.branch'.tr(),
            value: employee.branchName,
          ),
        ],
      ),
    );
  }
}

class _AbsenceField extends StatelessWidget {
  const _AbsenceField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Text('$label: $value', style: FontStyles.body(context)),
    );
  }
}
