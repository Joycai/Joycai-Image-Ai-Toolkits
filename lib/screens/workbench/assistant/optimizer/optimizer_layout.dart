/// Shared measurements for the transcript, composer and interactive cards.
abstract final class OptimizerLayout {
  /// The conversation and the composer stop here on a very wide column and
  /// centre, so the user's bubble does not drift a monitor's width away from
  /// the reply it answers. Wider than any column the three-pane layout
  /// produces at 1440, where the design runs full width.
  static const double transcriptMaxWidth = 960;

  /// Phone card actions: two equal buttons at this height (`A3a · 1d`).
  static const double phoneActionHeight = 36;
}
