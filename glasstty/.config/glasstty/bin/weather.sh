#!/bin/sh
# Now and the next days, from wttr.in, which goes by where the connection comes from.
curl -fs -m 8 'https://wttr.in/?format=j1' | /usr/bin/jq -r '
  def text: .weatherDesc[0].value | gsub("^ +| +$"; "");
  (.data // .) | (.current_condition[0] | "\(.temp_C)° \(text), feels like \(.FeelsLikeC)°", "wind \(.windspeedKmph) km/h, humidity \(.humidity)%"),
  (.weather[] | "\(.date[8:10])/\(.date[5:7])  \(.mintempC)° to \(.maxtempC)°  \(.hourly[4] | text)")'
