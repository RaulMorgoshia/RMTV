import 'dart:convert';
import 'dart:ffi';
import 'package:flutter/material.dart';
import 'package:fullscreen_window/fullscreen_window.dart';
import 'package:http/http.dart' as http;
import 'package:lecle_yoyo_player/lecle_yoyo_player.dart';

void main() {
  runApp(const MyApp());

}

class MyApp extends StatelessWidget {
  const MyApp({super.key});



  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyTV',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'MyTV App'),
    );


  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});



  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String accessToken = '';
  String m3u8Url = '';

  // ტოკენის გენერირება სერვერზე, ჩამოტვირთვა და ცვლადში შენახვა
  Future<void> _createToken() async {
    var headers = {
      'Origin': 'https://tv.myvideo.ge',
      'Content-Type': 'application/x-www-form-urlencoded'
    };

    var request = http.Request(
        'POST', Uri.parse('https://api.myvideo.ge/api/v1/auth/token'));
    request.bodyFields = {'client_id': '7', 'grant_type': 'client_implicit'};
    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      var jsonResponse = await response.stream.bytesToString();

      // გავპარსოთ დაბრუნებული ჯსონ პაკეტი
      Map<String, dynamic> jsonResponseMap = json.decode(jsonResponse);

      // ამოვაექსტრაქტოთ access_token ჯსონიდან და მივანიჭოთ ლოკალურ ცვლადს რომ შემდეგ სხვა მეთოდებშიც გამოვიყენოთ
      accessToken = jsonResponseMap['access_token'];

      print(accessToken);
    } else {
      print(response.reasonPhrase);
    }
  }

  // ჩამოვტვირთოთ ტვ პროგრამების სია, თან გადავცეთ ავტორიზაციის ტოკენი (რაც უკვე დავაგენერირეთ)
  Future<List<Map<String, String>>> _listTvPrograms() async {
    List<Map<String, String>> extractedData = [];
    // ტოკენის გენერირება და კეშირება
    await _createToken();


    var headers = {
      'Origin': 'https://tv.myvideo.ge',
      'Authorization': 'Bearer $accessToken'
    };
    var request = http.Request(
        'GET', Uri.parse('https://api.myvideo.ge/api/v1/channel?type=tv'));

    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();

    if (response.statusCode == 200) {
      var jsonData = await response.stream.bytesToString();

      // json-იდან data ელემენტების წაკითხვა
      List<dynamic> data = jsonDecode(jsonData)['data'];

      // slug და name -ის ამოღება პროგრამების სიიდან
      for (var item in data) {
        String slug = item['attributes']['slug'];
        String name = item['attributes']['name'];
        extractedData.add({'slug': slug, 'name': name});
      }
    } else {
      print(response.reasonPhrase);
    }

    return extractedData;
  }


  Future<void> _loadM3u8(String slug) async {
    // Handle tap on list item if needed
    var headers = {
      'Origin': 'https://tv.myvideo.ge',
      'Authorization': 'Bearer $accessToken'
    };
    var request = http.Request(
        'GET', Uri.parse('https://api.myvideo.ge/api/v1/channel/chunk/$slug'));

    request.headers.addAll(headers);

    http.StreamedResponse response = await request.send();
    var fileUrl = '';
    if (response.statusCode == 200) {
      var jsonData = await response.stream.bytesToString();

      // json-იდან data ელემენტების წაკითხვა
      Map<String, dynamic> data = jsonDecode(jsonData);

      // m3u8 -ის ამოღება ჯსონ-იდან
      fileUrl = data['data']['attributes']['file'];
    } else {
      print(response.reasonPhrase);
    }

    setState(() {
      m3u8Url = fileUrl;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

        body: OrientationBuilder(
            builder: (context, orientation) {

              return FutureBuilder(
                  future: _listTvPrograms(),
                  builder: (BuildContext context, AsyncSnapshot snapshot) {

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(
                        child: Text('Error: ${snapshot.error}'),
                      );
                    } else {
                      var extractedData = snapshot.data;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Visibility(
                            child: Center(

                            ),
                          ),
                            Expanded(
                              child: ListView.builder(
                                itemCount: extractedData.length,
                                itemBuilder: (BuildContext context, int index) {
                                  return ListTile(
                                    title: Text(
                                        extractedData[index]['name'] ?? ''),
                                    subtitle: Text(
                                        extractedData[index]['slug'] ?? ''),
                                    onTap: () {

                                     _loadM3u8(extractedData[index]['slug']);
                                      // Navigate to the next page when item is clicked
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => NextPage(token: m3u8Url),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                      );
                    }
                  }
              );
            }
        )
    );
  }
}


class NextPage extends StatelessWidget {
  final String token;

  NextPage({required this.token});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text('Next Page'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(token)
            ],
          ),
        )
    );
  }
}