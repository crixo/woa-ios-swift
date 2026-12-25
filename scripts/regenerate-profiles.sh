DEVICE_ID=DD5116D8-E681-5840-913F-7DF2EB3428CE

xcodebuild \
  -project src/myfirstios/myfirstios.xcodeproj \
  -scheme myfirstios \
  -configuration Release \
  -allowProvisioningUpdates \
  -destination "id=$DEVICE_ID" \
  build