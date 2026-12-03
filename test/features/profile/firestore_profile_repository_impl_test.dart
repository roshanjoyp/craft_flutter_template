import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:craft_flutter_template/core/utils/result.dart';
import 'package:craft_flutter_template/features/profile/data/firestore_profile_repository_impl.dart';
import 'package:craft_flutter_template/features/profile/domain/profile_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

typedef _Json = Map<String, dynamic>;

class _MockFirestore extends Mock implements FirebaseFirestore {}

// Firestore marks its reference types @sealed to stop app code subclassing
// them; mocking them in tests is the documented exception.
// ignore: subtype_of_sealed_class
class _MockCollection extends Mock implements CollectionReference<_Json> {}

// ignore: subtype_of_sealed_class
class _MockDocument extends Mock implements DocumentReference<_Json> {}

// ignore: subtype_of_sealed_class
class _MockSnapshot extends Mock implements DocumentSnapshot<_Json> {}

void main() {
  late _MockDocument doc;
  late FirestoreProfileRepositoryImpl repository;

  _MockSnapshot snapshotOf(_Json? data) {
    final _MockSnapshot snapshot = _MockSnapshot();
    when(snapshot.data).thenReturn(data);
    return snapshot;
  }

  String? codeOf<T>(Result<T> result) => result.fold(
    onSuccess: (_) => null,
    onFailure: (AppException e) => e.code,
  );

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(SetOptions(merge: true));
  });

  setUp(() {
    final _MockFirestore firestore = _MockFirestore();
    final _MockCollection collection = _MockCollection();
    doc = _MockDocument();
    when(() => firestore.collection('profiles')).thenReturn(collection);
    when(() => collection.doc('u1')).thenReturn(doc);
    repository = FirestoreProfileRepositoryImpl(firestore: firestore);
  });

  test('fetchProfile maps a document, or null when missing', () async {
    when(doc.get).thenAnswer(
      (_) async => snapshotOf(<String, dynamic>{'uid': 'u1', 'bio': 'hi'}),
    );
    expect((await repository.fetchProfile('u1')).getOrNull()!.bio, 'hi');

    when(doc.get).thenAnswer((_) async => snapshotOf(null));
    expect((await repository.fetchProfile('u1')).getOrNull(), isNull);
  });

  test('fetchProfile maps Firestore errors to profile codes', () async {
    for (final String code in <String>[
      'permission-denied',
      'unavailable',
      'deadline-exceeded',
      'aborted',
    ]) {
      when(
        doc.get,
      ).thenThrow(FirebaseException(plugin: 'cloud_firestore', code: code));
      expect(codeOf(await repository.fetchProfile('u1')), 'profile/$code');
    }
    when(doc.get).thenThrow(StateError('x'));
    expect(codeOf(await repository.fetchProfile('u1')), 'profile/unknown');
  });

  test('saveProfile merges non-null fields with a server timestamp', () async {
    when(() => doc.set(any(), any())).thenAnswer((_) async {});

    final Result<void> result = await repository.saveProfile(
      const ProfileEntity(uid: 'u1', displayName: 'Ada'),
    );

    expect(result.isSuccess, isTrue);
    final _Json data =
        verify(() => doc.set(captureAny(), any())).captured.single as _Json;
    expect(data['displayName'], 'Ada');
    expect(data.containsKey('bio'), isFalse);
    expect(data['updatedAt'], isA<FieldValue>());
  });

  test('saveProfile returns a Failure when the write fails', () async {
    when(() => doc.set(any(), any())).thenThrow(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    expect(
      codeOf(await repository.saveProfile(const ProfileEntity(uid: 'u1'))),
      'profile/unavailable',
    );
  });

  test('watchProfile maps snapshots and errors', () async {
    final StreamController<DocumentSnapshot<_Json>> snapshots =
        StreamController<DocumentSnapshot<_Json>>();
    when(doc.snapshots).thenAnswer((_) => snapshots.stream);

    final List<Object?> seen = <Object?>[];
    final Completer<void> done = Completer<void>();
    repository
        .watchProfile('u1')
        .listen(seen.add, onError: seen.add, onDone: done.complete);
    snapshots
      ..add(snapshotOf(<String, dynamic>{'uid': 'u1'}))
      ..add(snapshotOf(null))
      ..addError(StateError('x'));
    await snapshots.close();
    await done.future;

    expect((seen[0]! as ProfileEntity).uid, 'u1');
    expect(seen[1], isNull);
    expect(seen[2], isA<AppException>());
  });
}
