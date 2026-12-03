import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:craft_flutter_template/features/auth/data/firebase_auth_repository_impl.dart';
import 'package:craft_flutter_template/features/auth/data/firebase_federated_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

class _MockCredential extends Mock implements UserCredential {}

class _MockUser extends Mock implements User {}

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

class _MockGoogleAccount extends Mock implements GoogleSignInAccount {}

void main() {
  late _MockAuth auth;
  late _MockGoogleSignIn google;
  late _MockCredential credential;
  late FirebaseAuthRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(GoogleAuthProvider.credential(idToken: 'x'));
    registerFallbackValue(AppleAuthProvider());
  });

  setUp(() {
    auth = _MockAuth();
    google = _MockGoogleSignIn();
    final _MockUser user = _MockUser();
    when(() => user.uid).thenReturn('uid-1');
    when(() => user.email).thenReturn('a@b.c');
    when(() => user.displayName).thenReturn(null);
    when(() => user.photoURL).thenReturn(null);
    when(() => user.isAnonymous).thenReturn(false);
    credential = _MockCredential();
    when(() => credential.user).thenReturn(user);
    when(() => auth.currentUser).thenReturn(user);
    repository = FirebaseAuthRepositoryImpl(
      auth: auth,
      federated: FirebaseFederatedSignIn(auth: auth, googleSignIn: google),
    );
  });

  void googleReturns(String? idToken) {
    final _MockGoogleAccount account = _MockGoogleAccount();
    when(
      () => account.authentication,
    ).thenReturn(GoogleSignInAuthentication(idToken: idToken));
    when(
      () => google.initialize(serverClientId: any(named: 'serverClientId')),
    ).thenAnswer((_) async {});
    when(google.authenticate).thenAnswer((_) async => account);
  }

  test('currentUser maps the signed-in Firebase user', () {
    expect(repository.currentUser?.id, 'uid-1');
  });

  test('createUserWithEmailAndPassword returns the new user', () async {
    when(
      () => auth.createUserWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => credential);

    final Result<Object?> result = await repository
        .createUserWithEmailAndPassword(email: 'a@b.c', password: 'secret');
    expect(result.isSuccess, isTrue);
  });

  test('Google sign-in initializes once and exchanges the ID token', () async {
    googleReturns('id-token');
    when(
      () => auth.signInWithCredential(any()),
    ).thenAnswer((_) async => credential);

    expect((await repository.signInWithGoogle()).isSuccess, isTrue);
    expect((await repository.signInWithGoogle()).isSuccess, isTrue);
    verify(
      () => google.initialize(serverClientId: any(named: 'serverClientId')),
    ).called(1);
  });

  test('Google sign-in without an ID token fails with a setup hint', () async {
    googleReturns(null);
    final Result<Object?> result = await repository.signInWithGoogle();
    result.fold(
      onSuccess: (_) => fail('expected failure'),
      onFailure: (AppException e) =>
          expect(e.code, 'auth/missing-google-id-token'),
    );
  });

  test('Apple sign-in goes through the Apple provider', () async {
    when(
      () => auth.signInWithProvider(any()),
    ).thenAnswer((_) async => credential);
    expect((await repository.signInWithApple()).isSuccess, isTrue);
  });
}
