import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';
import 'package:zarailink_app/core/errors/app_error.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/api_service.dart';

class FarmPlotState {
  final bool isLoading;
  final Object? error; // worded by describeError

  /// True after createPlot() completes — triggers snackbar + pop
  final bool isSuccess;

  /// Locally accumulated list of plots registered this session
  final List<FarmPlot> plots;

  const FarmPlotState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
    this.plots = const [],
  });

  FarmPlotState copyWith({
    bool? isLoading,
    Object? error,
    bool clearError = false,
    bool? isSuccess,
    List<FarmPlot>? plots,
  }) {
    return FarmPlotState(
      isLoading: isLoading ?? this.isLoading,
      error:     clearError ? null : (error ?? this.error),
      isSuccess: isSuccess  ?? this.isSuccess,
      plots:     plots      ?? this.plots,
    );
  }
}

class FarmPlotNotifier extends Notifier<FarmPlotState> {
  @override
  FarmPlotState build() => const FarmPlotState();

  Future<void> createPlot({
    required String plotName,
    double? areaAcres,
    String? soilType,
    double? gpsLat,
    double? gpsLng,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, isSuccess: false);
    try {
      final plot = await UserRepository.instance.createFarmPlot(
        plotName:  plotName,
        areaAcres: areaAcres,
        soilType:  soilType,
        gpsLat:    gpsLat,
        gpsLng:    gpsLng,
      );
      state = state.copyWith(
        isLoading: false,
        isSuccess: true,
        plots: [...state.plots, plot],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  void resetSuccess() => state = state.copyWith(isSuccess: false);
  void clearError()   => state = state.copyWith(clearError: true);

  Object _friendlyError(Object e) {
    if (e is ApiException && e.statusCode == 409) {
      return AppError(title: tr('err_t_cannot'), message: tr('err_plot_limit'));
    }
    return e;
  }
}

final farmPlotProvider = NotifierProvider<FarmPlotNotifier, FarmPlotState>(
  FarmPlotNotifier.new,
);
