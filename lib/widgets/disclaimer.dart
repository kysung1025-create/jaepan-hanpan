import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 결과 화면에 항상 표시하는 면책 문구.
class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});

  static const text = 'AI 판결은 참고 의견이며 객관적 정답이나 법률적 판단이 아닙니다.';

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 14,
          color: context.tokens.navySoft,
        ),
        const SizedBox(width: AppTokens.xs),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
