import 'package:flutter/material.dart';

class MainLayout extends StatelessWidget {

  final String title;
  final Widget body;

  const MainLayout({
    super.key,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor:
          const Color(0xfff4f6f9),

      appBar: AppBar(

        backgroundColor:
            const Color(0xffff7e5f),

        title: const Text(
          "🍽️ Restaurant System",
        ),
      ),

      drawer: Drawer(

        child: ListView(

          children: [

            const DrawerHeader(

              decoration: BoxDecoration(
                color: Color(0xffff7e5f),
              ),

              child: Column(

                crossAxisAlignment:
                    CrossAxisAlignment.start,

                mainAxisAlignment:
                    MainAxisAlignment.end,

                children: [

                  Text(
                    "Restaurant System",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 10),

                  Text(
                    "👤 Admin",
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),

                ],
              ),
            ),

            drawerItem(
              context,
              icon: Icons.dashboard,
              title: "Dashboard",
            ),

            drawerItem(
              context,
              icon: Icons.restaurant_menu,
              title: "Menu",
            ),

            drawerItem(
              context,
              icon: Icons.receipt_long,
              title: "Orders",
            ),

            drawerItem(
              context,
              icon: Icons.bar_chart,
              title: "Reports",
            ),

            drawerItem(
              context,
              icon: Icons.people,
              title: "Users",
            ),

            drawerItem(
              context,
              icon: Icons.person,
              title: "Profile",
            ),

            drawerItem(
              context,
              icon: Icons.lock,
              title: "Change Password",
            ),

            const Divider(),

            drawerItem(
              context,
              icon: Icons.logout,
              title: "Logout",
              color: Colors.red,
            ),

          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: body,
      ),
    );
  }

  static Widget drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    Color color = Colors.black,
  }) {

    return ListTile(

      leading: Icon(icon, color: color),

      title: Text(
        title,
        style: TextStyle(color: color),
      ),

      onTap: () {

        // TODO:
        // Navigate to screen

        Navigator.pop(context);
      },
    );
  }
}