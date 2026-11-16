class ReadProgress {
  final String articleId;
  final double scrollRatio;
  final bool isRead;
  final int updatedAt; // epoch millis
  const ReadProgress(this.articleId, this.scrollRatio, this.isRead, this.updatedAt);
}

class Bookmark {
  final String articleId;
  final int createdAt;
  const Bookmark(this.articleId, this.createdAt);
}

class Note {
  final int id;
  final String articleId;
  final String content;
  final int createdAt;
  const Note(this.id, this.articleId, this.content, this.createdAt);
}
