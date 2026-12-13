part of '../../model_capabilities.dart';

// Declaration order is the persisted profile registry's iteration order.
// The explicit IDs are used by saved model settings and queued requests.
enum _GenerationProfile {
  geminiImage('geminiImage', _geminiImage),
  geminiImageLegacy('geminiImageLegacy', _geminiImageLegacy),
  geminiImagePro('geminiImagePro', _geminiImagePro),
  geminiImageV2('geminiImageV2', _geminiImageV2),
  geminiImageV21('geminiImageV21', _geminiImageV21),
  geminiImageV3('geminiImageV3', _geminiImageV3),
  imagen('imagen', _imagen),
  openaiImage('openaiImage', _openaiImage),
  veoVideo('veoVideo', _veoVideo),
  openaiVideo('openaiVideo', _openaiVideo),
  grokImagineVideo('grokImagineVideo', _grokImagineVideo),
  grokImagineVideoClassic('grokImagineVideoClassic', _grokImagineVideoClassic),
  grokImagineVideoLite('grokImagineVideoLite', _grokImagineVideoLite),
  dashscopeWanVideo('dashscopeWanVideo', _dashscopeWanVideo),
  xaiImage('xaiImage', _xaiImage),
  xaiImageLegacy('xaiImageLegacy', _xaiImageLegacy),
  dashscopeQwenImage('dashscopeQwenImage', _dashscopeQwenImage),
  dashscopeQwenImage21('dashscopeQwenImage21', _dashscopeQwenImage21),
  dashscopeQwenImage3('dashscopeQwenImage3', _dashscopeQwenImage3),
  dashscopeQwenImageEditMaxPlus('dashscopeQwenImageEditMaxPlus', _dashscopeQwenImageEditMaxPlus),
  dashscopeImageFallback('dashscopeImageFallback', _dashscopeImageFallback),
  dashscopeQwenImageFixed('dashscopeQwenImageFixed', _dashscopeQwenImageFixed),
  dashscopeQwenImageEdit('dashscopeQwenImageEdit', _dashscopeQwenImageEdit),
  dashscopeWanImage('dashscopeWanImage', _dashscopeWanImage),
  dashscopeWanImagePro('dashscopeWanImagePro', _dashscopeWanImagePro),
  midjourney('midjourney', _midjourney),
  openaiImage2('openaiImage2', _openaiImage2),
  openaiImage25('openaiImage25', _openaiImage25),
  openaiImage26('openaiImage26', _openaiImage26),
  minimaxImage('minimaxImage', _minimaxImage),
  minimaxVideo('minimaxVideo', _minimaxVideo),
  minimaxHighspeed('minimaxHighspeed', _minimaxHighspeed),
  minimaxLite('minimaxLite', _minimaxLite),
  minimaxMax('minimaxMax', _minimaxMax),
  minimaxH3Base('minimaxH3Base', _minimaxH3Base),
  seedream50Pro('seedream50Pro', _seedream50Pro),
  seedream50Lite('seedream50Lite', _seedream50Lite),
  seedream45('seedream45', _seedream45),
  seedream40('seedream40', _seedream40),
  seedream30('seedream30', _seedream30),
  seedreamGeneric('seedreamGeneric', _seedreamGeneric);

  const _GenerationProfile(this.id, this.capabilities);

  final String id;
  final ModelCapabilities capabilities;
}

const _idRoutedProfiles = [
  _GenerationProfile.openaiImage2,
  _GenerationProfile.openaiImage25,
  _GenerationProfile.openaiImage26,
  _GenerationProfile.geminiImageV2,
  _GenerationProfile.geminiImageV21,
  _GenerationProfile.geminiImageV3,
  _GenerationProfile.geminiImagePro,
  _GenerationProfile.geminiImageLegacy,
  _GenerationProfile.xaiImageLegacy,
  _GenerationProfile.grokImagineVideo,
  _GenerationProfile.grokImagineVideoClassic,
  _GenerationProfile.grokImagineVideoLite,
  _GenerationProfile.dashscopeWanVideo,
  _GenerationProfile.minimaxVideo,
  _GenerationProfile.minimaxHighspeed,
  _GenerationProfile.minimaxLite,
  _GenerationProfile.minimaxMax,
  _GenerationProfile.minimaxH3Base,
  _GenerationProfile.dashscopeWanImage,
  _GenerationProfile.dashscopeWanImagePro,
  _GenerationProfile.dashscopeQwenImageFixed,
  _GenerationProfile.dashscopeQwenImageEditMaxPlus,
  _GenerationProfile.dashscopeQwenImageEdit,
  _GenerationProfile.dashscopeQwenImage,
  _GenerationProfile.dashscopeQwenImage21,
  _GenerationProfile.dashscopeQwenImage3,
  _GenerationProfile.seedream50Pro,
  _GenerationProfile.seedream50Lite,
  _GenerationProfile.seedream45,
  _GenerationProfile.seedream40,
  _GenerationProfile.seedream30,
];

const _geminiImageProfiles = [
  _GenerationProfile.geminiImage,
  _GenerationProfile.geminiImageLegacy,
  _GenerationProfile.geminiImagePro,
  _GenerationProfile.geminiImageV2,
  _GenerationProfile.geminiImageV21,
  _GenerationProfile.geminiImageV3,
];

const _wanImageProfiles = [
  _GenerationProfile.dashscopeWanImage,
  _GenerationProfile.dashscopeWanImagePro,
];

// Alias selection is opt-in and independent of vendor routing. Each menu
// references registered profiles and keeps its own display order.
const _aliasProfiles = {
  WireProtocol.openaiImages: [
    _GenerationProfile.openaiImage,
    _GenerationProfile.openaiImage2,
    _GenerationProfile.openaiImage25,
    _GenerationProfile.openaiImage26,
  ],
  WireProtocol.xaiImages: [_GenerationProfile.xaiImage, _GenerationProfile.xaiImageLegacy],
  WireProtocol.geminiImagen: [_GenerationProfile.imagen],
  WireProtocol.geminiImage: _geminiImageProfiles,
  WireProtocol.geminiInteractionsImage: _geminiImageProfiles,
  WireProtocol.geminiVeo: [_GenerationProfile.veoVideo],
  WireProtocol.openaiVideos: [_GenerationProfile.openaiVideo],
  WireProtocol.xaiVideos: [
    _GenerationProfile.grokImagineVideo,
    _GenerationProfile.grokImagineVideoClassic,
    _GenerationProfile.grokImagineVideoLite,
  ],
  WireProtocol.dashscopeImagesSync: [
    _GenerationProfile.dashscopeImageFallback,
    _GenerationProfile.dashscopeQwenImage,
    _GenerationProfile.dashscopeQwenImage21,
    _GenerationProfile.dashscopeQwenImage3,
    _GenerationProfile.dashscopeQwenImageFixed,
    _GenerationProfile.dashscopeQwenImageEdit,
    _GenerationProfile.dashscopeQwenImageEditMaxPlus,
    ..._wanImageProfiles,
  ],
  WireProtocol.dashscopeImagesAsync: _wanImageProfiles,
  WireProtocol.dashscopeVideo: [_GenerationProfile.dashscopeWanVideo],
  WireProtocol.minimaxImages: [_GenerationProfile.minimaxImage],
  WireProtocol.minimaxVideo: [
    _GenerationProfile.minimaxVideo,
    _GenerationProfile.minimaxHighspeed,
    _GenerationProfile.minimaxLite,
    _GenerationProfile.minimaxMax,
  ],
  WireProtocol.minimaxH3BaseVideo: [_GenerationProfile.minimaxH3Base],
  WireProtocol.arkImages: [
    _GenerationProfile.seedreamGeneric,
    _GenerationProfile.seedream30,
    _GenerationProfile.seedream40,
    _GenerationProfile.seedream45,
    _GenerationProfile.seedream50Lite,
    _GenerationProfile.seedream50Pro,
  ],
  WireProtocol.midjourney: [_GenerationProfile.midjourney],
};
