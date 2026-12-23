import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/models.dart';
import 'core/providers.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'features/admin/admin_home.dart';
import 'features/admin/charity_verification_view.dart';
import 'features/customer/customer_home.dart';
import 'features/shops/shop_home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var ready = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
      const host = String.fromEnvironment(
        'EMULATOR_HOST',
        defaultValue: '10.0.2.2',
      );
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    }
    ready = true;
  } catch (_) {
    // Show setup guidance if the local Firebase configuration is unavailable.
  }
  runApp(ProviderScope(child: LastBiteApp(firebaseReady: ready)));
}

class LastBiteApp extends StatelessWidget {
  const LastBiteApp({super.key, required this.firebaseReady});
  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LastBite',
      theme: LastBiteTheme.light(),
      darkTheme: LastBiteTheme.dark(),
      home: firebaseReady ? const _AuthGate() : const _SetupScreen(),
    );
  }
}

class _SetupScreen extends StatelessWidget {
  const _SetupScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.restaurant_outlined, size: 68),
              SizedBox(height: 20),
              Text(
                'LastBite needs Firebase setup',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              Text(
                'Follow docs/FIREBASE_SETUP.md, then restart the app.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(authServiceProvider);
    return StreamBuilder<User?>(
      stream: service.authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snapshot.hasData) return const _SignInScreen();
        return StreamBuilder<AppProfile?>(
          stream: service.watchProfile(snapshot.data!.uid),
          builder: (context, profile) {
            if (profile.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (profile.hasError || profile.data == null) {
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Profile unavailable. Wait for setup to finish, check your connection, or sign in again.',
                      ),
                      TextButton(
                        onPressed: service.signOut,
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                ),
              );
            }
            return _RoleHome(profile: profile.data!);
          },
        );
      },
    );
  }
}

class _SignInScreen extends ConsumerStatefulWidget {
  const _SignInScreen();
  @override
  ConsumerState<_SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<_SignInScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final city = TextEditingController();
  var registering = false;
  var busy = false;
  UserRole role = UserRole.customer;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final emailError = validateEmailAddress(email.text);
    if (emailError != null) {
      setState(() => error = emailError);
      return;
    }
    if (registering) {
      final nameError = validateDisplayName(name.text);
      if (nameError != null) {
        setState(() => error = nameError);
        return;
      }
      if (role == UserRole.customer) {
        final cityError = validateCityName(city.text);
        if (cityError != null) {
          setState(() => error = cityError);
          return;
        }
      }
      final passwordError = validateNewPassword(password.text);
      if (passwordError != null) {
        setState(() => error = passwordError);
        return;
      }
    } else if (password.text.length < 6) {
      setState(() => error = 'Password must be at least 6 characters.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final auth = ref.read(authServiceProvider);
      if (registering) {
        await auth.register(
          email: email.text,
          password: password.text,
          displayName: name.text,
          role: role,
          city: city.text,
        );
      } else {
        await auth.signIn(email.text, password.text);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseAuthException
              ? (e.message ?? 'Sign in failed.')
              : e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  text: 'LastBite',
                  children: [
                    TextSpan(
                      text: '.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Good food deserves a second chance.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              if (registering) ...[
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<UserRole>(
                  initialValue: role,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(14),
                  dropdownColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  style: Theme.of(context).textTheme.bodyLarge,
                  decoration: const InputDecoration(labelText: 'Account type'),
                  items: const [
                    UserRole.customer,
                    UserRole.shop,
                    UserRole.charity,
                  ]
                      .map((value) {
                        final (label, icon) = switch (value) {
                          UserRole.customer => (
                            'Customer',
                            Icons.shopping_bag_outlined,
                          ),
                          UserRole.shop => (
                            'Shop',
                            Icons.storefront_outlined,
                          ),
                          UserRole.charity => (
                            'Charity',
                            Icons.volunteer_activism_outlined,
                          ),
                          UserRole.admin => (
                            'Admin',
                            Icons.admin_panel_settings_outlined,
                          ),
                        };
                        return DropdownMenuItem(
                          value: value,
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                size: 20,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(label),
                            ],
                          ),
                        );
                      })
                      .toList(),
                  onChanged: (value) => setState(() => role = value ?? role),
                ),
                const SizedBox(height: 12),
                if (role == UserRole.customer) ...[
                  TextField(
                    controller: city,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Your city',
                      helperText: 'See food offered in your city',
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: registering
                      ? 'At least 8 characters with a letter and a number'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : submit,
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(registering ? 'Create account' : 'Sign in'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        registering = !registering;
                        error = null;
                      }),
                child: Text(
                  registering
                      ? 'I already have an account'
                      : 'Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RoleHome extends ConsumerWidget {
  const _RoleHome({required this.profile});
  final AppProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting =
        profile.role == UserRole.charity && !profile.charityApproved;
    final title = switch (profile.role) {
      UserRole.customer => 'Find food',
      UserRole.shop => 'Your shop',
      UserRole.charity =>
        waiting
            ? (profile.charityReviewStatus == 'rejected'
                  ? 'Verification rejected'
                  : 'Approval pending')
            : 'Charity donations',
      UserRole.admin => 'Admin portal',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _ProfileScreen(profile: profile),
              ),
            ),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: TweenAnimationBuilder<double>(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        tween: Tween(begin: 0, end: 1),
        builder: (context, value, child) =>
            Opacity(opacity: value, child: child),
        child:
            profile.role == UserRole.customer &&
                normalizeCity(profile.city).isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Choose your city to find food nearby.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _ProfileScreen(profile: profile),
                          ),
                        ),
                        child: const Text('Set my city'),
                      ),
                    ],
                  ),
                ),
              )
            : profile.role == UserRole.admin
            ? const AdminHome()
            : profile.role == UserRole.customer
            ? const CustomerHome()
            : profile.role == UserRole.shop
            ? const ShopHome()
            : profile.role == UserRole.charity && profile.charityApproved
            ? const CustomerHome(charity: true)
            : CharityVerificationView(profile: profile),
      ),
    );
  }
}

class _ProfileScreen extends ConsumerStatefulWidget {
  const _ProfileScreen({required this.profile});
  final AppProfile profile;

  @override
  ConsumerState<_ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<_ProfileScreen> {
  late final TextEditingController name = TextEditingController(
    text: widget.profile.displayName,
  );
  late final TextEditingController city = TextEditingController(
    text: widget.profile.city,
  );
  bool busy = false;
  String? error;
  bool locating = false;

  Future<void> suggestCity() async {
    setState(() {
      locating = true;
      error = null;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission denied. Enter your city manually.',
        );
      }
      final position = await Geolocator.getCurrentPosition();
      final places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (places.isEmpty || (places.first.locality ?? '').isEmpty) {
        throw Exception('City not found. Enter it manually.');
      }
      if (mounted) setState(() => city.text = places.first.locality!);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not suggest a city. Enter it manually.');
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(authServiceProvider).updateProfile(name.text, city.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          if (widget.profile.role == UserRole.customer) ...[
            const SizedBox(height: 12),
            TextField(
              controller: city,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your city'),
            ),
            OutlinedButton.icon(
              onPressed: locating ? null : suggestCity,
              icon: const Icon(Icons.my_location),
              label: Text(locating ? 'Finding city…' : 'Suggest from location'),
            ),
          ],
          const SizedBox(height: 16),
          Text('Email: ${FirebaseAuth.instance.currentUser?.email ?? ''}'),
          const SizedBox(height: 8),
          Text('Account type: ${widget.profile.role.name}'),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Saving…' : 'Save profile'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: busy
                ? null
                : () async {
                    await ref.read(authServiceProvider).signOut();
                    if (context.mounted) Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    ),
  );
}
