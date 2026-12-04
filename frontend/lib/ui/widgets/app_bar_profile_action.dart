import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import 'profile_detail_popup.dart';
import 'user_avatar_widget.dart';

class AppBarBrandTitle extends StatelessWidget {
  final String title;

  const AppBarBrandTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/logo_tembakauid.png',
            width: 28,
            height: 28,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class AppBarProfileAction extends StatelessWidget {
  final UserModel user;

  const AppBarProfileAction({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Center(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => ProfileDetailPopup.show(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 112),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UserAvatarWidget(
                    fotoProfil: user.fotoProfil,
                    radius: 15,
                    onDarkBackground: true,
                    showRing: true,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
