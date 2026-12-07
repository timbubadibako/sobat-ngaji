import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/home_summary.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';
import '../datasources/supabase_home_remote_data_source.dart';

/// Coordinates the Home data source and maps technical errors to failures.
class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl({required this._remoteDataSource});

  final HomeRemoteDataSource _remoteDataSource;

  @override
  Future<HomeSummary> loadHomeSummary({String? userName}) async {
    try {
      return await _remoteDataSource.fetchHomeSummary(userName: userName);
    } on AppFailure catch (e) {
      // Re-throw with original failure message to see exact cause
      rethrow;
    } catch (e) {
      throw AppFailure(
        code: 'home_load_failed',
        message: 'Ringkasan gagal dimuat: $e',
      );
    }
  }
}

final homeRemoteDataSourceProvider = Provider<HomeRemoteDataSource>((ref) {
  return SupabaseHomeRemoteDataSource();
});

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepositoryImpl(
    remoteDataSource: ref.watch(homeRemoteDataSourceProvider),
  );
});
