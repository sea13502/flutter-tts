import 'package:flutter/material.dart';
import 'webview_page.dart';
import '../database/url_storage.dart';

class UrlInputPage extends StatefulWidget {
  const UrlInputPage({super.key});

  @override
  State<UrlInputPage> createState() => _UrlInputPageState();
}

class _UrlInputPageState extends State<UrlInputPage> {
  final TextEditingController _urlController = TextEditingController();
  final List<String> _savedUrls = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUrls();
  }

  Future<void> _loadUrls() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await UrlStorage.instance.load();

      if (!mounted) return;

      setState(() {
        _savedUrls.clear();
        _savedUrls.addAll(UrlStorage.instance.urls);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('加载失败: $e', isError: true);
    }
  }

  Future<void> _saveUrl() async {
    final url = _urlController.text.trim();

    if (url.isEmpty) {
      _showSnackBar('请输入网址', isError: true);
      return;
    }

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      _showSnackBar('请输入有效的网址（以 http:// 或 https:// 开头）', isError: true);
      return;
    }

    try {
      final success = await UrlStorage.instance.addUrl(url);

      if (!mounted) return;

      if (!success) {
        _showSnackBar('该网址已存在', isError: true);
        return;
      }

      setState(() {
        _savedUrls.insert(0, url);
      });

      _urlController.clear();
      _showSnackBar('网址已保存');
    } catch (e) {
      _showSnackBar('保存失败: $e', isError: true);
    }
  }

  Future<void> _deleteUrl(int index) async {
    final url = _savedUrls[index];

    try {
      await UrlStorage.instance.removeUrl(url);

      if (!mounted) return;

      setState(() {
        _savedUrls.removeAt(index);
      });

      _showSnackBar('已删除');
    } catch (e) {
      _showSnackBar('删除失败: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openUrl(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WebViewPage(
          url: url,
          title: _extractDomain(url),
        ),
      ),
    );
  }

  String _extractDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host;
    } catch (_) {
      return '网页浏览';
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('网址收藏'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.deepPurple.shade50,
              Colors.purple.shade50,
              Colors.white,
            ],
          ),
        ),
        child: Column(
          children: [
            // 输入区域
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: '输入网址，例如：https://www.baidu.com',
                      prefixIcon: const Icon(Icons.link),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _urlController,
                        builder: (context, value, child) {
                          return value.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _urlController.clear();
                                  },
                                )
                              : const SizedBox.shrink();
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _saveUrl(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _saveUrl,
                      icon: const Icon(Icons.save),
                      label: const Text('保存网址'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 分隔线
            const Divider(height: 1),

            // 保存的网址列表
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _savedUrls.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.bookmark_border,
                                size: 80,
                                color: Colors.grey.shade300,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '还没有保存的网址',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _savedUrls.length,
                          itemBuilder: (context, index) {
                            final url = _savedUrls[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.deepPurple.shade100,
                                  child: Icon(
                                    Icons.link,
                                    color: Colors.deepPurple,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  _extractDomain(url),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.open_in_new),
                                      color: Colors.blue,
                                      onPressed: () => _openUrl(url),
                                      tooltip: '打开',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      color: Colors.red,
                                      onPressed: () => _deleteUrl(index),
                                      tooltip: '删除',
                                    ),
                                  ],
                                ),
                                onTap: () => _openUrl(url),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
