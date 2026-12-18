// Photo capture: the file limits, and the guard that keeps a bad file from
// reaching storage.
//
// `Override` is not exported by flutter_riverpod 3.1.0, so override lists stay
// untyped literals (TASKS.md, Discovered, 2026-09-05).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_flutter/data/members/members_repository.dart';
import 'package:logfitness_flutter/data/photos/member_photos_repository.dart';
import 'package:logfitness_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_flutter/features/members/member_admin_controller.dart';
import 'package:logfitness_flutter/features/members/widgets/member_photo_field.dart';

class _FakePhotosRepository implements MemberPhotosRepository {
  int uploadCount = 0;
  int removeCount = 0;
  String? lastContentType;

  /// Set to make the next upload hang until completed by hand.
  Completer<void>? hang;

  @override
  Future<String> upload({
    required String orgId,
    required String memberId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    uploadCount++;
    lastContentType = contentType;
    if (hang != null) await hang!.future;
    return '$orgId/$memberId/1.jpg';
  }

  @override
  Future<void> remove(String path) async {
    removeCount++;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class _FakeMembersRepository implements MembersRepository {
  String? lastPath;
  int setPathCount = 0;

  @override
  Future<void> setPhotoPath(String memberId, String? path) async {
    setPathCount++;
    lastPath = path;
  }

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

void main() {
  late _FakePhotosRepository photos;
  late _FakeMembersRepository members;
  late ProviderContainer container;

  setUp(() {
    photos = _FakePhotosRepository();
    members = _FakeMembersRepository();
    container = ProviderContainer(
      overrides: [
        memberPhotosRepositoryProvider.overrideWithValue(photos),
        membersRepositoryProvider.overrideWithValue(members),
      ],
    );
    container.listen<bool>(memberAdminProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  MemberAdmin notifier() => container.read(memberAdminProvider.notifier);

  test('content type is read from the bytes, not the file name', () {
    Uint8List bytes(List<int> head) =>
        Uint8List.fromList(<int>[...head, 0, 0, 0, 0]);

    expect(
      photoContentTypeFor(bytes(<int>[0xFF, 0xD8, 0xFF, 0xE0])),
      'image/jpeg',
    );
    expect(
      photoContentTypeFor(
        bytes(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      ),
      'image/png',
    );
    expect(
      photoContentTypeFor(
        bytes(<int>[
          ...'RIFF'.codeUnits,
          0x10, 0, 0, 0, //
          ...'WEBP'.codeUnits,
        ]),
      ),
      'image/webp',
    );
    // A HEIC ("....ftypheic") is not passed off as a JPEG: it is refused.
    expect(
      photoContentTypeFor(bytes(<int>[0, 0, 0, 0x18, ...'ftypheic'.codeUnits])),
      isNull,
    );
    expect(photoContentTypeFor(Uint8List(0)), isNull);
  });

  test('uploads, then stores the path', () async {
    final outcome = await notifier().setPhoto(
      memberId: 'm-1',
      orgId: 'org-1',
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      contentType: 'image/jpeg',
    );

    expect(outcome, isA<MemberAdminSucceeded>());
    expect(photos.uploadCount, 1);
    // Upload first: the other order points a member at a file that does not
    // exist.
    expect(members.setPathCount, 1);
    expect(members.lastPath, 'org-1/m-1/1.jpg');
  });

  test(
    'an upload that hangs gives up as a failure the desk can retry',
    () async {
      photos.hang = Completer<void>();
      final outcome = await notifier().setPhoto(
        memberId: 'm-1',
        orgId: 'org-1',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        contentType: 'image/jpeg',
        timeout: const Duration(milliseconds: 20),
      );

      expect(outcome, isA<MemberAdminFailed>());
      final failure = (outcome as MemberAdminFailed).failure;
      expect(failure.isRefusal, isFalse, reason: 'so a Retry is offered');
      expect(failure.message, contains('too long'));
      // Not left "already saving": a Retry can start straight away.
      expect(container.read(memberAdminProvider), isFalse);

      photos.hang!.complete();
    },
  );

  test('a file the bucket would refuse never reaches storage', () async {
    final tooBig = await notifier().setPhoto(
      memberId: 'm-1',
      orgId: 'org-1',
      bytes: Uint8List(kMaxPhotoBytes + 1),
      contentType: 'image/jpeg',
    );

    expect(tooBig, isA<MemberAdminFailed>());
    expect((tooBig as MemberAdminFailed).failure.kind, FailureKind.invalid);
    expect(tooBig.failure.message, contains('5 MB'));
    expect(photos.uploadCount, 0);

    final wrongType = await notifier().setPhoto(
      memberId: 'm-1',
      orgId: 'org-1',
      bytes: Uint8List.fromList(<int>[1]),
      contentType: 'application/pdf',
    );

    expect(wrongType, isA<MemberAdminFailed>());
    expect(photos.uploadCount, 0);
  });

  test('clearing unsets the row before deleting the object', () async {
    final outcome = await notifier().clearPhoto(
      memberId: 'm-1',
      path: 'org-1/m-1/1.jpg',
    );

    expect(outcome, isA<MemberAdminSucceeded>());
    // A member still showing a face they asked to have removed is the failure
    // that matters; a leftover object in a private bucket is not.
    expect(members.lastPath, isNull);
    expect(photos.removeCount, 1);
  });

  test('clearing a member who had no photo deletes nothing', () async {
    await notifier().clearPhoto(memberId: 'm-1');
    expect(members.setPathCount, 1);
    expect(photos.removeCount, 0);
  });
}
