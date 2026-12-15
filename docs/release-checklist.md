# Release checklist: checks on a real iPhone

The automated tests run the alert, contacts and Nearby flows against stand-ins. A simulator cannot
send a text, and the UI tests stub location and Apple Maps. So the code that talks to Messages, the
contact picker, Core Location and MapKit is only ever exercised by hand.

Run every step below on a physical iPhone, on the build that will be submitted, before each
release. Use your own number or a consenting person's as the trusted contact. Never confirm a 999
call: cancel at the confirmation.

## Alert

- [ ] Add yourself as a trusted contact and raise an alert. Messages opens with the right recipient
      and a body carrying the time, the battery level and your location.
- [ ] Send it. The app says the message was handed to Messages, and the message arrives.
- [ ] Open the map link in the received message. It shows where you actually were.
- [ ] Raise an alert and cancel the composer with Cancel, then again by swiping it down. Both times
      the app says the alert was not sent.
- [ ] With two or more contacts, the composer lists every one of them.
- [ ] Turn on Airplane Mode and raise an alert. The composer still opens, and the app does not
      claim the message was delivered.

## Location

- [ ] On a fresh install, raise an alert before answering the location prompt. The alert is not
      delayed and the message says location is unavailable.
- [ ] Allow location, then raise an alert indoors. The message arrives within a few seconds and
      states how accurate the location is.
- [ ] Deny location in Settings. The app says so and offers Settings, and an alert still sends.
- [ ] Turn Precise Location off. The app treats the location as unavailable and does not send an
      approximate one as if it were exact.

## Trusted contacts

- [ ] Pick a contact with several numbers. The picker asks which number, and that number is saved.
- [ ] Pick a contact with no phone number. The app explains why it cannot be added.
- [ ] Cancel the picker. Nothing is added and the Add button works again.
- [ ] Remove a contact, force quit, and reopen. The contact is still gone.
- [ ] Restart the phone and open the app before and after the first unlock. The contact list loads.

## Nearby

- [ ] With signal, Nearby shows the nearest police station with a distance and a walking route, and
      Directions opens Apple Maps.
- [ ] In Airplane Mode, Nearby says the search could not be done and offers to try again. The alert
      and the support directory still work.
- [ ] Leave Nearby while a search is running and come back. It recovers without an error.

## Region

- [ ] With the phone's region set to United Kingdom, the 999 button and the reporting routes show.
- [ ] Set the phone's region to another country. The app says UK services are hidden and offers a
      way to say you are in the UK. Choose it: the 999 button and reporting routes appear and stay
      after a relaunch.
- [ ] Tap the 999 button and cancel at the confirmation. The confirmation names 999.

## Calls and Test Mode

- [ ] Call a helpline from Get help. The confirmation shows the same number the phone then dials.
- [ ] Turn on Test Mode. Every screen that can call or text says so, and calls and texts go to the
      07700 900xxx stand-in numbers.
- [ ] Leave the app and return. Test Mode is off.

## Privacy

- [ ] Open the app switcher from the Trusted contacts screen. The app's card shows the cover, not
      names or numbers.
- [ ] With VoiceOver on, the alert button, the 999 button and each Call button are announced with
      what they do.
