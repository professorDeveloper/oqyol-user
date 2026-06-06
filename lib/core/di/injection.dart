import 'dart:io';

import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/check_auth_status.dart';
import '../../features/auth/domain/usecases/complete_register.dart';
import '../../features/auth/domain/usecases/delete_session.dart';
import '../../features/auth/domain/usecases/get_sessions.dart';
import '../../features/auth/domain/usecases/logout_user.dart';
import '../../features/auth/domain/usecases/send_otp.dart';
import '../../features/auth/domain/usecases/verify_otp.dart';
import '../../features/auth/presentation/bloc/auth/auth_bloc.dart';
import '../../features/auth/presentation/bloc/phone/phone_bloc.dart';
import '../../features/auth/presentation/bloc/register/register_bloc.dart';
import '../../features/auth/presentation/bloc/sessions/sessions_bloc.dart';
import '../../features/auth/presentation/bloc/verify/verify_bloc.dart';
import '../../features/intro/data/datasources/intro_local_data_source.dart';
import '../../features/intro/data/repositories/intro_repository_impl.dart';
import '../../features/intro/domain/repositories/intro_repository.dart';
import '../../features/intro/domain/usecases/has_seen_intro.dart';
import '../../features/intro/domain/usecases/mark_intro_seen.dart';
import '../../features/intro/presentation/bloc/intro_cubit.dart';
import '../../features/geo/data/datasources/geo_remote_data_source.dart';
import '../../features/map/data/mapbox_directions_service.dart';
import '../../features/map/data/mapbox_geocoding_service.dart';
import '../../features/orders/data/datasources/orders_remote_data_source.dart';
import '../../features/orders/data/recent_destinations_storage.dart';
import '../../features/orders/data/repositories/orders_repository_impl.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/domain/usecases/create_order.dart';
import '../../features/home_address/data/home_address_local_storage.dart';
import '../../features/home_address/data/saved_places_storage.dart';
import '../../features/home_address/presentation/bloc/home_address_cubit.dart';
import '../../features/home_address/presentation/bloc/saved_places_cubit.dart';
import '../../features/notifications/data/datasources/notifications_remote_data_source.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/presentation/bloc/notifications_cubit.dart';
import '../../features/disputes/data/datasources/disputes_remote_data_source.dart';
import '../../features/disputes/data/repositories/disputes_repository_impl.dart';
import '../../features/disputes/domain/repositories/disputes_repository.dart';
import '../../features/disputes/presentation/bloc/create_dispute_cubit.dart';
import '../../features/disputes/presentation/bloc/disputes_cubit.dart';
import '../../features/orders/presentation/bloc/active_order_cubit.dart';
import '../../features/orders/presentation/bloc/create_order_cubit.dart';
import '../../features/orders/presentation/bloc/my_orders_cubit.dart';
import '../../features/orders/presentation/bloc/order_draft_cubit.dart';
import '../../features/routes/data/datasources/routes_remote_data_source.dart';
import '../../features/routes/data/repositories/routes_repository_impl.dart';
import '../../features/routes/domain/repositories/routes_repository.dart';
import '../../features/routes/domain/usecases/search_routes.dart';
import '../../features/routes/presentation/bloc/routes_cubit.dart';
import '../../features/geo/data/repositories/geo_repository_impl.dart';
import '../../features/geo/domain/repositories/geo_repository.dart';
import '../../features/geo/domain/usecases/get_districts.dart';
import '../../features/geo/domain/usecases/get_regions.dart';
import '../../features/geo/presentation/bloc/geo_cubit.dart';
import '../../features/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/domain/usecases/delete_account.dart';
import '../../features/profile/domain/usecases/get_me.dart';
import '../../features/profile/domain/usecases/request_account_deletion.dart';
import '../../features/profile/domain/usecases/update_me.dart';
import '../../features/profile/presentation/bloc/deletion_cubit.dart';
import '../../features/profile/presentation/bloc/profile_cubit.dart';
import '../network/auth_interceptor.dart';
import '../network/dio_client.dart';
import '../network/logging_interceptor.dart';
import '../storage/token_storage.dart';

final GetIt sl = GetIt.instance;

Future<void> setupDi({required Future<void> Function() onAuthFailure}) async {
  await Hive.initFlutter();
  final box = await Hive.openBox<String>(TokenStorage.boxName);
  final introBox = await Hive.openBox<bool>(IntroLocalDataSourceImpl.boxName);
  final homeAddressBox =
      await Hive.openBox<String>(HomeAddressLocalStorage.boxName);
  final recentDestBox =
      await Hive.openBox<String>(RecentDestinationsStorage.boxName);

  sl.registerSingleton<Box<String>>(box);
  sl.registerSingleton<Box<bool>>(introBox);
  sl.registerSingleton<Box<String>>(
    homeAddressBox,
    instanceName: 'homeAddressBox',
  );
  sl.registerSingleton<Box<String>>(
    recentDestBox,
    instanceName: 'recentDestBox',
  );
  sl.registerLazySingleton<TokenStorage>(() => TokenStorage(sl()));
  sl.registerLazySingleton<HomeAddressLocalStorage>(
    () => HomeAddressLocalStorage(sl<Box<String>>(instanceName: 'homeAddressBox')),
  );
  sl.registerLazySingleton<HomeAddressCubit>(() => HomeAddressCubit(sl()));
  sl.registerLazySingleton<SavedPlacesStorage>(
    () => SavedPlacesStorage(
      sl<Box<String>>(instanceName: 'homeAddressBox'),
    ),
  );
  sl.registerLazySingleton<SavedPlacesCubit>(() => SavedPlacesCubit(sl()));
  sl.registerLazySingleton<RecentDestinationsStorage>(
    () => RecentDestinationsStorage(
      sl<Box<String>>(instanceName: 'recentDestBox'),
    ),
  );

  final refreshDio = DioClient.create();
  final authedDio = DioClient.create()
    ..interceptors.add(
      AuthInterceptor(
        storage: sl<TokenStorage>(),
        refreshDio: refreshDio,
        onAuthFailure: onAuthFailure,
      ),
    );

  final logger = LoggingInterceptor();
  authedDio.interceptors.add(logger);
  refreshDio.interceptors.add(logger);

  sl.registerSingleton<Dio>(authedDio, instanceName: 'authedDio');
  sl.registerSingleton<Dio>(refreshDio, instanceName: 'refreshDio');

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remote: sl(),
      storage: sl(),
      getDeviceName: _resolveDeviceName,
    ),
  );

  sl.registerLazySingleton(() => SendOtp(sl()));
  sl.registerLazySingleton(() => VerifyOtp(sl()));
  sl.registerLazySingleton(() => CompleteRegister(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));
  sl.registerLazySingleton(() => GetSessions(sl()));
  sl.registerLazySingleton(() => DeleteSession(sl()));
  sl.registerLazySingleton(() => CheckAuthStatus(sl()));

  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(checkAuthStatus: sl(), logoutUser: sl()),
  );
  sl.registerFactory(() => PhoneBloc(sendOtp: sl()));
  sl.registerFactory(() => VerifyBloc(verifyOtp: sl()));
  sl.registerFactory(() => RegisterBloc(completeRegister: sl()));
  sl.registerFactory(
    () => SessionsBloc(getSessions: sl(), deleteSession: sl()),
  );

  sl.registerLazySingleton<IntroLocalDataSource>(
    () => IntroLocalDataSourceImpl(sl<Box<bool>>()),
  );
  sl.registerLazySingleton<IntroRepository>(() => IntroRepositoryImpl(sl()));
  sl.registerLazySingleton(() => HasSeenIntro(sl()));
  sl.registerLazySingleton(() => MarkIntroSeen(sl()));
  sl.registerFactory(() => IntroCubit(markIntroSeen: sl()));

  sl.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetMe(sl()));
  sl.registerLazySingleton(() => UpdateMe(sl()));
  sl.registerLazySingleton(() => RequestAccountDeletion(sl()));
  sl.registerLazySingleton(() => DeleteAccount(sl()));
  sl.registerLazySingleton<ProfileCubit>(
    () => ProfileCubit(getMe: sl(), updateMe: sl()),
  );
  sl.registerFactory(
    () => DeletionCubit(requestDeletion: sl(), deleteAccount: sl()),
  );

  sl.registerLazySingleton<GeoRemoteDataSource>(
    () => GeoRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<GeoRepository>(() => GeoRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetRegions(sl()));
  sl.registerLazySingleton(() => GetDistricts(sl()));
  sl.registerLazySingleton(
    () => GeoCubit(getRegions: sl(), getDistricts: sl()),
  );

  sl.registerLazySingleton(
    () => MapboxDirectionsService(sl<Dio>(instanceName: 'refreshDio')),
  );
  sl.registerLazySingleton(
    () => MapboxGeocodingService(sl<Dio>(instanceName: 'refreshDio')),
  );

  sl.registerLazySingleton<RoutesRemoteDataSource>(
    () => RoutesRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<RoutesRepository>(
    () => RoutesRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => SearchRoutes(sl()));
  sl.registerFactory(() => RoutesCubit(searchRoutes: sl()));

  sl.registerLazySingleton<OrdersRemoteDataSource>(
    () => OrdersRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<OrdersRepository>(
    () => OrdersRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => CreateOrder(sl()));
  sl.registerFactory(() => CreateOrderCubit(createOrder: sl()));
  sl.registerFactory(() => MyOrdersCubit(repo: sl()));
  sl.registerFactoryParam<ActiveOrderCubit, String, void>(
    (orderId, _) => ActiveOrderCubit(repo: sl(), orderId: orderId),
  );

  sl.registerLazySingleton<OrderDraftCubit>(() => OrderDraftCubit());

  sl.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<NotificationsCubit>(
    () => NotificationsCubit(repo: sl()),
  );

  sl.registerLazySingleton<DisputesRemoteDataSource>(
    () => DisputesRemoteDataSourceImpl(sl<Dio>(instanceName: 'authedDio')),
  );
  sl.registerLazySingleton<DisputesRepository>(
    () => DisputesRepositoryImpl(sl()),
  );
  sl.registerFactory(() => DisputesCubit(repo: sl()));
  sl.registerFactory(() => CreateDisputeCubit(disputes: sl(), orders: sl()));
}

Future<String> _resolveDeviceName() async {
  try {
    return 'Oqyol ${Platform.operatingSystem}';
  } catch (_) {
    return 'Oqyol mobile';
  }
}
