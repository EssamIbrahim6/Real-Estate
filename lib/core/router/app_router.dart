import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:real_estate_app/features/agent/presentation/cubit/agent_details_cubit.dart';
import 'package:real_estate_app/features/agent/presentation/pages/agent_details_screen.dart';
import 'package:real_estate_app/features/estate_details/presentation/cubit/estate_details_cubit.dart';
import 'package:real_estate_app/features/estate_details/presentation/pages/estate_details_screen.dart';
import 'package:real_estate_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:real_estate_app/features/home/presentation/pages/home_screen.dart';
import 'package:real_estate_app/features/estate_details/presentation/pages/fullscreen_gallery_screen.dart';
import 'package:real_estate_app/features/listing/presentation/cubit/listing_cubit.dart';
import 'package:real_estate_app/features/listing/presentation/pages/category_estates_screen.dart';
import 'package:real_estate_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:real_estate_app/features/search/presentation/pages/search_screen.dart';
import 'package:real_estate_app/features/chat/presentation/pages/chat_screen.dart';
import 'package:real_estate_app/features/chat/presentation/pages/conversation_screen.dart';
import 'package:real_estate_app/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:real_estate_app/features/chat/domain/entities/chat_launch_request.dart';
import 'package:real_estate_app/features/profile/presentation/pages/profile_screen.dart';
import 'package:real_estate_app/features/profile/presentation/pages/settings_screen.dart';
import 'package:real_estate_app/features/profile/presentation/pages/edit_profile_screen.dart';
import 'package:real_estate_app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:real_estate_app/features/profile/presentation/cubit/profile_edit_cubit.dart';
import 'package:real_estate_app/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:real_estate_app/features/favorites/presentation/pages/favorites_screen.dart';
import 'package:real_estate_app/features/map/domain/models/map_screen_args.dart';
import 'package:real_estate_app/features/map/presentation/cubit/map_cubit.dart';
import 'package:real_estate_app/features/map/presentation/pages/estate_map_screen.dart';
import 'package:real_estate_app/features/booking/domain/entities/booking_entity.dart';
import 'package:real_estate_app/features/booking/presentation/cubit/booking_cubit.dart';
import 'package:real_estate_app/features/booking/presentation/cubit/booking_history_cubit.dart';
import 'package:real_estate_app/features/booking/presentation/pages/book_tour_screen.dart';
import 'package:real_estate_app/features/booking/presentation/pages/booking_details_screen.dart';
import 'package:real_estate_app/features/booking/presentation/pages/booking_history_screen.dart';
import 'package:real_estate_app/features/notifications/presentation/pages/notifications_screen.dart';

import '../di/dependency_injection.dart';
import '../navigation/main_navigation_shell.dart';
import 'route_names.dart';
import '../../features/estate/domain/entities/estate_entity.dart';
import '../../features/estate/presentation/cubit/my_properties_cubit.dart';
import '../../features/estate/presentation/pages/add_property_screen.dart';
import '../../features/estate/presentation/pages/property_management_screen.dart';
import '../../l10n/generated/app_localizations.dart';

// Splash & Onboarding
import '../../features/splash/screens/splash_screen.dart';
import '../../features/onboarding/screens/onboarding_screen_1.dart';

// Auth
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/pages/forgot_password_screen.dart';
import '../../features/auth/presentation/pages/login_screen.dart';
import '../../features/auth/presentation/pages/otp_verification_screen.dart';
import '../../features/auth/presentation/pages/register_screen.dart';
import '../../features/auth/presentation/pages/welcome_screen.dart';

// Support
import '../../features/support/presentation/pages/faq_support_screen.dart';

// Account Setup
import '../../features/account_setup/presentation/cubit/account_setup_cubit.dart';
import '../../features/account_setup/presentation/pages/account_success_screen.dart';
import '../../features/account_setup/presentation/pages/location_screen.dart';
import '../../features/account_setup/presentation/pages/payment_method_screen.dart';
import '../../features/account_setup/presentation/pages/personal_info_screen.dart';
import '../../features/account_setup/presentation/pages/real_estate_preferences_screen.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'rootNav');
  static final GlobalKey<NavigatorState> _homeNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'homeNav');
  static final GlobalKey<NavigatorState> _searchNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'searchNav');
  static final GlobalKey<NavigatorState> _chatNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'chatNav');
  static final GlobalKey<NavigatorState> _profileNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'profileNav');

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.root,
    routes: [
      // Splash
      GoRoute(
        path: AppRoutes.root,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding
      GoRoute(
        path: AppRoutes.onBoarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Auth Routes
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        name: 'forgot-password',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: ForgotPasswordScreen(
            initialEmail: state.extra as String? ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.otpVerification,
        name: 'otp-verification',
        builder: (context, state) {
          final email = state.extra as String? ?? 'user@example.com';
          return BlocProvider(
            create: (_) => sl<AuthCubit>(),
            child: OtpVerificationScreen(email: email),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainNavigationShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<HomeCubit>()..loadHome(),
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _searchNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.search,
                name: 'search',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<SearchCubit>(),
                  child: const SearchScreen(),
                ),
              ),
              GoRoute(
                path: AppRoutes.searchAi,
                name: 'search-ai',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<SearchCubit>(),
                  child: SearchScreen(
                    initialPrompt: state.extra is String
                        ? state.extra as String
                        : '',
                    startInAiMode: true,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _chatNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                name: 'chat',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<ChatCubit>(),
                  child: const ChatScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _profileNavigatorKey,
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (_) => sl<AuthCubit>()),
                    BlocProvider(
                      create: (_) => sl<ProfileCubit>()..loadProfile(),
                    ),
                  ],
                  child: const ProfileScreen(),
                ),
              ),
              GoRoute(
                path: AppRoutes.settings,
                name: 'settings',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<AuthCubit>(),
                  child: SettingsScreen(email: state.extra as String? ?? ''),
                ),
              ),
              GoRoute(
                path: AppRoutes.editProfile,
                name: 'edit-profile',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<ProfileEditCubit>()..loadProfile(),
                  child: const EditProfileScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.chatConversation,
        name: AppRoutes.chatConversationName,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final l10n = AppLocalizations.of(context);
          final query = state.uri.queryParameters;
          final currentUserUid = FirebaseAuth.instance.currentUser?.uid;
          final agentUserUid = query['agentUserUid']?.trim();
          final agentId = query['agentId']?.trim();
          final estateId = query['estateId']?.trim();
          final launchRequest =
              currentUserUid != null &&
                  currentUserUid.isNotEmpty &&
                  agentUserUid?.isNotEmpty == true &&
                  agentId?.isNotEmpty == true &&
                  estateId?.isNotEmpty == true
              ? ChatLaunchRequest(
                  customerUid: currentUserUid,
                  agentUserUid: agentUserUid!,
                  agentId: agentId!,
                  estateId: estateId!,
                )
              : null;
          return BlocProvider(
            create: (_) => sl<ChatCubit>(),
            child: ConversationScreen(
              conversationId:
                  launchRequest?.conversationId ??
                  state.pathParameters['conversationId'] ??
                  '',
              title:
                  state.uri.queryParameters['title'] ??
                  l10n?.chatAgentLabel ??
                  'Agent',
              estateId: estateId,
              currentUserUid: currentUserUid,
              launchRequest: launchRequest,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.favorites,
        name: 'favorites',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<FavoritesCubit>()..loadFavorites(),
          child: const FavoritesScreen(),
        ),
      ),
      // Support
      GoRoute(
        path: AppRoutes.faqSupport,
        name: 'faq-support',
        builder: (context, state) => const FaqSupportScreen(),
      ),

      // Account Setup Flow: Persistent Single Cubit across all 4 screens
      ShellRoute(
        builder: (context, state, child) {
          return BlocProvider<AccountSetupCubit>(
            create: (_) => sl<AccountSetupCubit>(),
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.accountSetupLocation,
            name: 'account-setup-location',
            builder: (context, state) => const LocationScreen(),
          ),
          GoRoute(
            path: AppRoutes.accountSetupPreferences,
            name: 'account-setup-preferences',
            builder: (context, state) => const RealEstatePreferencesScreen(),
          ),
          GoRoute(
            path: AppRoutes.accountSetupPayment,
            name: 'account-setup-payment',
            builder: (context, state) => const PaymentMethodScreen(),
          ),
          GoRoute(
            path: AppRoutes.accountSetupPersonalInfo,
            name: 'account-setup-personal-info',
            builder: (context, state) => const PersonalInfoScreen(),
          ),
        ],
      ),

      // Account Setup Success (outside the shell)
      GoRoute(
        path: AppRoutes.accountSetupSuccess,
        name: 'account-setup-success',
        builder: (context, state) => const AccountSuccessScreen(),
      ),
      GoRoute(
        path: AppRoutes.agentDetails,
        name: AppRoutes.agentDetailsName,
        builder: (context, state) {
          final agentId = state.pathParameters['agentId'] ?? '';
          return BlocProvider(
            create: (_) => sl<AgentDetailsCubit>()..loadAgentDetails(agentId),
            child: AgentDetailsScreen(agentId: agentId),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.propertyDetails}/:estateId',
        name: 'property-details',
        builder: (context, state) {
          final estateId = state.pathParameters['estateId'] ?? '';
          final estate = state.extra is EstateEntity
              ? state.extra as EstateEntity
              : null;
          return BlocProvider(
            create: (_) =>
                sl<EstateDetailsCubit>()
                  ..loadEstateDetails(estateId, initialEstate: estate),
            child: EstateDetailsScreen(estateId: estateId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.categoryListings,
        name: AppRoutes.categoryListingsName,
        builder: (context, state) {
          final categoryId = state.pathParameters['categoryId']?.trim() ?? '';
          final categoryName = state.uri.queryParameters['name']?.trim();
          final request = categoryId.isEmpty
              ? null
              : ListingRequest(
                  type: ListingType.category,
                  title: categoryName?.isNotEmpty == true
                      ? categoryName!
                      : 'Category Listings',
                  categoryId: categoryId,
                );
          if (request == null) {
            return const Scaffold(
              body: Center(child: Text('The category ID is invalid.')),
            );
          }
          return BlocProvider(
            create: (_) => sl<ListingCubit>()..load(request),
            child: CategoryEstatesScreen(request: request),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.listings,
        name: AppRoutes.listingsName,
        builder: (context, state) {
          final type = state.pathParameters['type'];
          final title = state.uri.queryParameters['title']?.trim();
          final city = state.uri.queryParameters['city']?.trim();
          final routeType = switch (type) {
            'featured' => ListingType.featured,
            'all' => ListingType.all,
            'city' when city?.isNotEmpty == true => ListingType.city,
            'nearby' => ListingType.nearby,
            _ => null,
          };
          final extra = state.extra;
          final request = routeType == null
              ? null
              : routeType == ListingType.nearby
              ? extra is ListingRequest && extra.type == ListingType.nearby
                    ? extra
                    : null
              : ListingRequest(
                  type: routeType,
                  title: title?.isNotEmpty == true
                      ? title!
                      : routeType == ListingType.featured
                      ? 'Featured Estates'
                      : routeType == ListingType.city
                      ? city!
                      : 'All Estates',
                  city: routeType == ListingType.city ? city : null,
                );
          return BlocProvider(
            create: (_) => sl<ListingCubit>()..load(request),
            child: ListingsScreen(request: request),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.fullscreenGallery,
        name: AppRoutes.fullscreenGalleryName,
        builder: (context, state) {
          final request = state.extra;
          if (request is! FullscreenGalleryRequest) {
            return const Scaffold(
              body: Center(
                child: Text('The image gallery could not be opened.'),
              ),
            );
          }
          return FullscreenGalleryScreen(
            images: request.images,
            initialIndex: request.initialIndex,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.map,
        name: 'map',
        builder: (context, state) {
          final args = state.extra is MapScreenArgs
              ? state.extra as MapScreenArgs
              : null;
          return BlocProvider(
            create: (_) => sl<MapCubit>(),
            child: EstateMapScreen(args: args),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.addProperty,
        name: 'add-property',
        builder: (context, state) => const AddPropertyScreen(),
      ),
      GoRoute(
        path: AppRoutes.myProperties,
        name: AppRoutes.myPropertiesName,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<MyPropertiesCubit>(),
          child: const PropertyManagementScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.bookTour,
        name: AppRoutes.bookTourName,
        builder: (context, state) {
          final args = state.extra is BookTourArgs
              ? state.extra as BookTourArgs
              : null;
          if (args == null) {
            return const Scaffold(
              body: Center(child: Text('Invalid booking arguments.')),
            );
          }
          return BlocProvider(
            create: (_) => sl<BookingCubit>(),
            child: BookTourScreen(args: args),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.myBookings,
        name: AppRoutes.myBookingsName,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<BookingHistoryCubit>(),
          child: const BookingHistoryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.bookingDetails,
        name: AppRoutes.bookingDetailsName,
        builder: (context, state) {
          final booking = state.extra is BookingEntity
              ? state.extra as BookingEntity
              : null;
          if (booking == null) {
            return const Scaffold(
              body: Center(child: Text('Invalid booking details.')),
            );
          }
          return BlocProvider(
            create: (_) => sl<BookingCubit>(),
            child: BookingDetailsScreen(booking: booking),
          );
        },
      ),

      GoRoute(
        path: AppRoutes.notifications,
        name: AppRoutes.notificationsName,
        builder: (context, state) => const NotificationsScreen(),
      ),
      // Home Screen
      // GoRoute(
      //   path: AppRoutes.home,
      //   name: 'home',
      //   builder: (context, state) => Scaffold(
      //     appBar: AppBar(
      //       title: const Text('Real Estate Home'),
      //       actions: [
      //         IconButton(
      //           icon: const Icon(Icons.help_outline),
      //           onPressed: () => context.pushNamed('faq-support'),
      //         ),
      //       ],
      //     ),
      //     body: const Center(
      //       child: Text(
      //         'Welcome to your Dream Home!',
      //         style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      //       ),
      //     ),
      //   ),
      // ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(child: Text('No route defined for ${state.uri.toString()}')),
    ),
  );
}
