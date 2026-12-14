import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/features/common/skeleton.dart';

/// The profile before it is read: face and name, the plan card, history rows.
class MemberDetailSkeleton extends StatelessWidget {
  const MemberDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: <Widget>[
      SkeletonRows(count: 1, leading: 56),
      SkeletonBlocks(
        count: 1,
        height: 128,
        padding: EdgeInsets.symmetric(horizontal: Brand.spaceMd),
      ),
      SkeletonRows(count: 4),
    ],
  );
}
