import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:serv5_hub/core/di/service_locator.dart';
import 'package:serv5_hub/core/theming/app_colors_extension.dart';
import 'package:serv5_hub/core/widgets/feedback/custom_error_widget.dart';
import 'package:serv5_hub/core/widgets/loading/custom_circle_progress_indicator.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_cubit.dart';
import 'package:serv5_hub/features/requests/presentation/manager/requests_state.dart';
import 'package:serv5_hub/features/requests/presentation/view/widget/leave_balance_card.dart';
import 'package:serv5_hub/features/requests/presentation/view/widget/requestactions.dart';
import 'package:serv5_hub/features/requests/presentation/view/widget/requestfilters.dart';
import 'package:serv5_hub/features/requests/presentation/view/widget/requests_header.dart';
import 'package:serv5_hub/features/requests/presentation/view/widget/requestsheader.dart'
    as requests_list;
import 'package:serv5_hub/features/requests/presentation/view/widget/requestslist.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String languageCode = context.locale.languageCode;
    return BlocProvider<RequestsCubit>(
      create: (_) =>
          getIt<RequestsCubit>()..loadRequests(languageCode: languageCode),
      child: const _RequestsScreenView(),
    );
  }
}

class _RequestsScreenView extends StatelessWidget {
  const _RequestsScreenView();

  @override
  Widget build(BuildContext context) {
    final AppColorsExtension colors = context.colors;
    final RequestsCubit cubit = context.read<RequestsCubit>();

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<RequestsCubit, RequestsState>(
          listenWhen: (RequestsState previous, RequestsState current) =>
              current.page != null &&
              current.errorMessage != null &&
              previous.errorMessage != current.errorMessage,
          listener: (BuildContext context, RequestsState state) {
            final String? error = state.errorMessage;
            if (error != null && error.trim().isNotEmpty) {
              ScaffoldMessenger.maybeOf(context)
                ?..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(error)));
            }
          },
          builder: (BuildContext context, RequestsState state) {
            if (state.isInitialLoading) {
              return const CustomCircleProgressIndicator();
            }
            if (state.errorMessage != null && state.page == null) {
              return CustomErrorWidget(
                errorMessage: state.errorMessage,
                onRetry: () => cubit.loadRequests(
                  languageCode: context.locale.languageCode,
                ),
              );
            }

            final page = state.page;
            if (page == null) return const SizedBox.shrink();

            return RefreshIndicator(
              onRefresh: () =>
                  cubit.loadRequests(languageCode: context.locale.languageCode),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsetsDirectional.fromSTEB(20.w, 20.h, 20.w, 24.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const RequestsHeader(),
                    SizedBox(height: 30.h),
                    LeaveBalanceCard(
                      balanceCard: page.balanceCard,
                      balances: page.balances,
                    ),
                    SizedBox(height: 22.h),
                    const RequestActions(),
                    SizedBox(height: 22.h),
                    RequestFilters(
                      statuses: page.filterOptions.statuses,
                      requestTypes: page.filterOptions.requestTypes,
                      selectedStatus: state.selectedStatus,
                      selectedRequestType: state.selectedRequestType,
                      onStatusSelected: (String status) => cubit.selectStatus(
                        status,
                        languageCode: context.locale.languageCode,
                      ),
                      onRequestTypeSelected: (String requestType) =>
                          cubit.selectRequestType(
                            requestType,
                            languageCode: context.locale.languageCode,
                          ),
                    ),
                    SizedBox(height: 14.h),
                    const requests_list.RequestsHeader(),
                    SizedBox(height: 14.h),
                    RequestsList(
                      requests: page.requests,
                      hasMore: page.pagination.hasMore,
                      isLoadingMore: state.isLoadingMore,
                      onLoadMore: () => cubit.loadNextPage(
                        languageCode: context.locale.languageCode,
                      ),
                    ),
                    if (state.isLoading)
                      Padding(
                        padding: EdgeInsets.only(top: 12.h),
                        child: const CustomCircleProgressIndicator(size: 24),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
