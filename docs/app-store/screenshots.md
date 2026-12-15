# Screenshots

App Store Connect needs at least one screenshot for each iPhone size group it asks for, and takes up
to ten. As of December 2026 the large Dynamic Island group (iPhone 18 Pro Max, 17 Pro Max, 16 Pro Max,
iPhone Air) accepts 1320 x 2868, 1290 x 2796 or 1260 x 2736 pixels in portrait, and App Store Connect
scales those down for smaller phones. Check the size list on App Store Connect Help's screenshot
specifications page before uploading, since it changes with each new iPhone.

## Which screens, in this order

Take them in the simulator on the largest Pro Max model Xcode offers, with **Test Mode off** (the
banner would confuse the listing) and with the region set to United Kingdom.

1. **Alert tab** with two trusted contacts, showing the Alert my contacts button and the 999 button.
   Use Ofcom drama numbers such as 07700 900001 for the contacts, and names that are clearly made up.
2. **The alert message** in the Messages sheet. A simulator cannot show this sheet, so take it on a
   real iPhone with Test Mode on and crop the banner out, or leave this one out.
3. **Get help** with the support directory and an Open now label.
4. **When you cannot speak**: the 55 Silent Solution and text-to-999 guidance.
5. **Learn**: rights for one nation.
6. **Nearby**: the nearest police station with a walking route. Use a simulated location in a city
   centre (Features > Location > Custom Location), never your own.
7. **iPhone safety features**: the Check In or Safety Check guide.

Optional captions, if the screenshots are framed: "Alert your people in two taps", "999, never by
accident", "Help when you cannot speak", "Every UK helpline, checked", "Know your rights", "Find the
nearest police station", "Use the safety features your iPhone already has".

## Things to avoid

- No real names, numbers or addresses anywhere, including the status bar carrier name.
- No screenshot that suggests the app contacts the police or anyone else by itself.
- No tip screen in the main set. It is not what the app is for.
- Set the simulator's status bar to a clean state first:
  `xcrun simctl status_bar booted override --time 9:41 --batteryLevel 100 --cellularBars 4`.
