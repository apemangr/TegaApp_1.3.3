if [ "$CONFIGURATION" == "Debug-tega" ] || [ "$CONFIGURATION" == "Release-tega" ]; then
  cp Runner/tega/GoogleService-Info.plist Runner/GoogleService-Info.plist
elif [ "$CONFIGURATION" == "Debug-crealab" ] || [ "$CONFIGURATION" == "Release-crealab" ]; then
  cp Runner/crealab/GoogleService-Info.plist Runner/GoogleService-Info.plist
fi

