import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {

  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {

    return Drawer(

      child: ListView(

        children: [

          const DrawerHeader(

            decoration: BoxDecoration(
              color: Colors.deepOrange,
            ),

            child: Center(

              child: Text(
                "🍽 Restaurant System",

                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          drawerItem(
            context,
            Icons.dashboard,
            "Dashboard",
            "/dashboard",
          ),

          drawerItem(
            context,
            Icons.restaurant_menu,
            "Menu",
            "/menu",
          ),

          drawerItem(
            context,
            Icons.receipt_long,
            "Orders",
            "/orders",
          ),

          drawerItem(
            context,
            Icons.bar_chart,
            "Reports",
            "/reports",
          ),

          drawerItem(
            context,
            Icons.people,
            "Users",
            "/users",
          ),

          drawerItem(
            context,
            Icons.lock,
            "Change Password",
            "/change-password",
          ),

          drawerItem(
            context,
            Icons.logout,
            "Logout",
            "/login",
          ),
        ],
      ),
    );
  }

  Widget drawerItem(
      BuildContext context,
      IconData icon,
      String title,
      String route,
      ) {

    return ListTile(

      leading: Icon(icon),

      title: Text(title),

      onTap: () {

        Navigator.pushNamed(
          context,
          route,
        );
      },
    );
  }
}