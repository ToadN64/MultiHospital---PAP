import "package:flutter/material.dart";

class UserHome extends StatelessWidget {
  const UserHome ({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context){
    return Center(
      child: Text(
        "HomePage",
        style: TextStyle(fontSize: 50),
    ),
    );
  }
}
