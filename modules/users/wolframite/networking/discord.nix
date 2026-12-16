# Discord config
{...}: {
  flake.modules.homeManager.wolframite-discord = {
    lib,
    options,
    ...
  }: {
    key = "wolframite-discord#homeManager";
    config =
      lib.optionalAttrs
      (lib.hasAttrByPath ["programs" "nixcord"] options) {
        programs.nixcord = {
          # Configuration for vencord
          config.plugins = {
            blurNsfw.enable = true;
            clearUrls.enable = true;
            copyUserUrls.enable = true;
            onePingPerDm.enable = true;
            alwaysAnimate = {
              enable = true;
              serverBanners = false;
              nameplates = false;
            };
            alwaysExpandRoles.enable = true;
            alwaysTrust.enable = true;
            anonymiseFileNames.enable = true;
            betterFolders.enable = true;
            betterGifAltText.enable = true;
            betterRoleContext.enable = true;
            betterRoleDot.enable = true;
            betterSettings.enable = true;
            betterUploadButton.enable = true;
            biggerStreamPreview.enable = true;
            consoleJanitor = {
              enable = true;
              disableLoggers = true;
            };
            copyFileContents.enable = true;
            fakeNitro = {
              enable = true;
              enableStreamQualityBypass = false;
            };
            fixImagesQuality.enable = true;
            noTypingAnimation.enable = true;
            noUnblockToJump.enable = true;
            petpet.enable = true;
            pictureInPicture.enable = true;
            readAllNotificationsButton.enable = true;
            reverseImageSearch.enable = true;
            serverInfo.enable = true;
            silentTyping.enable = true;
            voiceDownload.enable = true;
            voiceMessages.enable = true;
            # Disable promos
            questify = {
              enable = true;
              disableQuestsEverything = true;
              disableSponsoredBanner = true;
            };
            # Youtube embeds
            betterYouTubeEmbeds = {
              enable = true;
              blockAds = true;
              fixBlockedEmbeds = true;
            };
            # Disable analytics
            noTrack = {
              enable = true;
              disableAnalytics = true;
              allowBadgeTracking = true;
            };
            crashHandler = {
              enable = true;
              attemptToPreventCrashes = true;
            };
            # Disable shit features
            declutter = {
              enable = true;
              removeNameplate = false;
              removeDisplayNameStyles = false;
            };
          };
        };
      };
  };
}
