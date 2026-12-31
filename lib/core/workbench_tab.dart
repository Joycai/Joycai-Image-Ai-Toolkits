/// Persisted tab IDs. Append new tabs without reordering existing IDs.
abstract final class WorkbenchTab {
  static const int image = 0;
  static const int comparator = 1;
  static const int mask = 2;
  static const int crop = 3;
  static const int assistant = 4;
  static const int video = 5;
  static const int imageProcessing = 6;
  static const int count = imageProcessing + 1;

  /// The two tabs that are the gallery: image and video generation.
  static bool isGallery(int index) => index == image || index == video;
  static bool isMode(int index) => isGallery(index) || index == imageProcessing;
}
