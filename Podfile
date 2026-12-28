platform :ios, '16.0'

target 'TakasMobil00' do
  use_frameworks!

  pod 'FirebaseAuth', '~> 12.0'
  pod 'FirebaseFirestore', '~> 12.0'
  pod 'FirebaseStorage', '~> 12.0'
  pod 'SDWebImageSwiftUI', '~> 2.2'
end

post_install do |installer|
  # Some pods still declare iOS versions that current Xcode releases no longer support.
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
    end
  end
end
