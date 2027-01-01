import 'package:apprem_v1/Data/datasources/account_local_data_source.dart';
import 'package:apprem_v1/Data/datasources/detail_line_data_source.dart';
import 'package:apprem_v1/Data/datasources/user_local_data_source.dart';
import 'package:apprem_v1/Data/respositories/account_repository_impl.dart';
import 'package:apprem_v1/Data/respositories/user_repository_impl.dart';
import 'package:apprem_v1/Data/security/integrity_signer.dart';
import 'package:apprem_v1/Data/services/camera_service_impl.dart';
import 'package:apprem_v1/Data/services/pdf_service_impl.dart';
import 'package:apprem_v1/Data/services/signature_service_impl.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/user_repository.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/pdf_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Domain/usecases/User/get_or_create_user_use_case.dart';
import 'package:apprem_v1/Domain/usecases/User/migrate_user_from_cloud_usecase.dart';
import 'package:apprem_v1/Domain/usecases/User/update_user_profile_usecase.dart';
import 'package:apprem_v1/Domain/usecases/account/get_or_create_account_use_case.dart';
import 'package:apprem_v1/Domain/usecases/account/migrate_account_from_cloud_usecase.dart';
import 'package:apprem_v1/Domain/usecases/account/update_account_profile_use_case.dart';
import 'package:apprem_v1/Domain/usecases/account/update_account_subscription_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/create_client_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/delete_client_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/get_clients_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/update_client_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/capture_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_image_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/delete_local_signature_usecase.dart';
import 'package:apprem_v1/Domain/usecases/media/save_signature_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/create_product_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/get_products_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/update_product_usecase.dart';
import 'package:apprem_v1/Domain/usecases/remission/create_remission_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/generate_pdf_and_share_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/generate_remission_pdf_usecase.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_folio_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_historial_remission_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_remission_by_id_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/search_remissions_usecase.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:apprem_v1/Data/database/app_database.dart';

import 'package:apprem_v1/Domain/usecases/product/delete_product_use_case.dart';

import 'package:apprem_v1/Data/datasources/client_local_data_source.dart';
import 'package:apprem_v1/Data/datasources/product_local_data_source.dart'; 
import 'package:apprem_v1/Data/datasources/remission_local_data_source.dart';

import 'Domain/respositories_interfaces/client_repository.dart';
import 'Data/respositories/client_repository_impl.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';
import 'package:apprem_v1/Data/respositories/product_repository_impl.dart';
import 'Domain/respositories_interfaces/remission_repository.dart';
import 'Data/respositories/remission_repository_impl.dart';

final sl = GetIt.instance; //sl es la instancia global de Get

Future<void> init() async{
  //Registra una unica instancia de la base de datos a toda la app
  sl.registerSingleton<AppDatabase>(AppDatabase());
  //DATA SOUIRCE
  /// Se inicializa solo cuando alguien los pide por primera vez
  /// Se inyecta la instancia AppDatabase que se regitra arriba en el sl
  sl.registerLazySingleton<AccountLocalDataSource>(
    () => AccountLocalDataSourceImpl(sl<AppDatabase>()),
  );

  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(sl<AppDatabase>()),
  );

  sl.registerLazySingleton<ProductLocalDataSource>(
    () => ProductLocalDataSourceImpl(sl<AppDatabase>()),
  );

  sl.registerLazySingleton<ClientLocalDataSource>(
    () => ClientLocalDataSourceImpl(sl<AppDatabase>()),
  );

  sl.registerLazySingleton<DetailLineDataSource>(
    () => DetailLineDataSourceImpl(sl<AppDatabase>()),
  );
  sl.registerLazySingleton<RemissionLocalDataSource>(
    () => RemissionLocalDataSourceImpl(
      sl<AppDatabase>(),
      sl<DetailLineDataSource>(),
    ),
  );
  //Local security 
  final integritySigner = IntegritySigner();
  await integritySigner.initialize();
  sl.registerSingleton<IntegritySigner>(integritySigner);

  //repositories
  sl.registerLazySingleton<AccountRepository>(
    () => AccountRepositoryImpl(
      localDataSource: sl<AccountLocalDataSource>(),
    ),
  );

  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(
      localDataSource: sl<UserLocalDataSource>(),
    ),
  );

  sl.registerLazySingleton<ProductRepository>(
    () => ProductRepositoryImpl(
      localDataSource: sl<ProductLocalDataSource>(),
    ),
  );

  sl.registerLazySingleton<ClientRepository>(
    () => ClientRepositoryImpl(
      localDataSource: sl<ClientLocalDataSource>(),
    ),
  );

  sl.registerLazySingleton<RemissionRepository>(
    () => RemissionRepositoryImpl(
      sl<RemissionLocalDataSource>(),
      sl<IntegritySigner>(),
    ),
  );

  //USE CASEs
  //Account
  sl.registerLazySingleton(
    () => GetOrCreateAccountUseCase(sl<AccountRepository>()),
  );
  sl.registerLazySingleton(
    () => UpdateAccountProfileUseCase(sl<AccountRepository>()),
  );
  sl.registerLazySingleton(
    () => MigrateAccountFromCloudUsecase(sl<AccountRepository>()),
  );
  sl.registerLazySingleton(
    () => UpdateAccountSubscriptionUsecase(sl<AccountRepository>()),
  );
//User
  sl.registerLazySingleton(
    () => GetOrCreateUserUseCase(sl<UserRepository>()),
  );
  sl.registerLazySingleton(
    () => UpdateUserProfileUsecase(sl<UserRepository>()),
  );
  sl.registerLazySingleton(
    () => MigrateUserFromCloudUsecase(sl<UserRepository>()),
  );

// Product
  sl.registerLazySingleton(
    () => GetProductsUsecase(sl<ProductRepository>()),
  );
  sl.registerLazySingleton(
    () => CreateProductUsecase(sl<ProductRepository>()),
  );
  sl.registerLazySingleton(
    () => UpdateProductUsecase(sl<ProductRepository>()),
  );
  sl.registerLazySingleton(
    () => DeleteProductUseCase(sl<ProductRepository>()),
  );

// Client
  sl.registerLazySingleton(
    () => GetClientsUsecase(sl<ClientRepository>()),
  );
  sl.registerLazySingleton(
    () => CreateClientUsecase(sl<ClientRepository>()),
  );
  sl.registerLazySingleton(
    () => UpdateClientUsecase(sl<ClientRepository>()),
  );
  sl.registerLazySingleton(
    () => DeleteClientUsecase(sl<ClientRepository>()),
  );
//Remission
  sl.registerLazySingleton(()=> CreateRemissionUseCase(sl<RemissionRepository>()));
  sl.registerLazySingleton(()=> GetFolioUseCase(sl<RemissionRepository>()));
  sl.registerLazySingleton(()=> GetHistorialRemissionUseCase(sl<RemissionRepository>()));
  sl.registerLazySingleton(()=> GeneratePdfAndShareUseCase(sl<PdfServices>()));
  sl.registerLazySingleton(()=> GetRemissionByIdUseCase(sl<RemissionRepository>()));
  sl.registerLazySingleton(()=> GenerateRemissionPdfUsecase(sl<PdfServices>()));
  sl.registerLazySingleton(()=> SearchRemissionsUseCase(sl<RemissionRepository>()));

 //External services
  // Registra el contrato de la cámara apuntando a su implementación nativa
  sl.registerLazySingleton<CameraServices>(() => CameraServiceImpl());
  sl.registerLazySingleton<SignatureService>(()=> SignatureServiceImpl());
  sl.registerLazySingleton<PdfServices>(()=> PdfServiceImpl());
  //MEDIA
  sl.registerLazySingleton(
    ()=> CaptureImageUsecase(sl<CameraServices>()),
  );
  sl.registerLazySingleton(
    ()=> DeleteLocalImageUsecase(sl<CameraServices>()),
  );
  sl.registerLazySingleton(
    ()=> SaveSignatureUsecase(sl<SignatureService>()),
  );
  sl.registerLazySingleton(
    ()=> DeleteLocalSignatureUsecase(sl<SignatureService>()),
  );
  

  //BLOCS
  //registerFactory por que el BlLoC se debe cerrar y volver a crear opara evitar fugas de memoria
  sl.registerFactory(
    () => HistorialBloc(
      getRemissionsHistory: sl<GetHistorialRemissionUseCase>(),
      getRemissionById: sl<GetRemissionByIdUseCase>(),
      searchRemissions: sl<SearchRemissionsUseCase>(),
      ),
  );
  sl.registerFactory(
    ()=> RemformBloc(
      getClients: sl<GetClientsUsecase>(),
      getProducts: sl<GetProductsUsecase>(),
      getNextFolio: sl<GetFolioUseCase>(),
      createRemission: sl<CreateRemissionUseCase>(),
    ),
  );
  sl.registerFactory(
    () => DeviceActionBloc(
      captureImage: sl<CaptureImageUsecase>(),
      deleteLocalImage: sl<DeleteLocalImageUsecase>(),
      saveSignature: sl<SaveSignatureUsecase>(),
      deleteLocalSignature: sl<DeleteLocalSignatureUsecase>(),
    ),
  );
  sl.registerFactory(
    () => PdfGenerateBloc(
      generateRemissionPdf: sl<GenerateRemissionPdfUsecase>(),
      generatePdfAndShare: sl<GeneratePdfAndShareUseCase>(),
    ),
  );
  sl.registerFactory(
    ()=> ProductBloc(
      getProducts: sl<GetProductsUsecase>(),
      createProduct: sl<CreateProductUsecase>(),
      updateProduct: sl<UpdateProductUsecase>(),
      deleteProduct: sl<DeleteProductUseCase>(),
    )
  );
  sl.registerFactory(
    ()=> ClientBloc(
      getClients: sl<GetClientsUsecase>(),
      createClient: sl<CreateClientUsecase>(),
      updateClient: sl<UpdateClientUsecase>(),
      deleteClient: sl<DeleteClientUsecase>(),
      )
  );
  sl.registerFactory(
    ()=> SessionBloc(
      getOrCreateAccount: sl<GetOrCreateAccountUseCase>(),
      updateAccountProfile: sl<UpdateAccountProfileUseCase>(),
      migrateAccountFromCloud: sl<MigrateAccountFromCloudUsecase>(),
      updateAccountSubscription: sl<UpdateAccountSubscriptionUsecase>(),
      getOrCreateUser: sl<GetOrCreateUserUseCase>(),
      updateUserProfile: sl<UpdateUserProfileUsecase>(),
      migrateUserFromCloud: sl<MigrateUserFromCloudUsecase>(),
      captureImage: sl<CaptureImageUsecase>(),
      deleteLocalImage: sl<DeleteLocalImageUsecase>(),
      saveSignature: sl<SaveSignatureUsecase>(),
      deleteLocalSignature: sl<DeleteLocalSignatureUsecase>(),
    ),
  );
}


