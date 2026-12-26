// The short Quick help tips shown by the dialog in the page header.
// Each page has its own key, so the header only needs to know that key.

/// The Quick help tips of every page, keyed by the page name.
const Map<String, List<String>> quickHelpTips = {
  'dictionary': [
    'Type a letter or a word in the search box to filter the signs.',
    'Use the All, Alphabet, Words and Favorites chips to narrow the list.',
    'The Hands menu keeps only one-handed or two-handed signs.',
    'Tap a sign card to open its photo or frames, notes and steps.',
    'Tap the heart on a sign to keep it under Favorites.',
    'Compare shows two look-alike letters side by side and how to tell '
        'them apart.',
    'Find by camera: sign a letter and its page opens.',
  ],
  'connect': [
    'Create an account or sign in. The laptop running the ASL Coms server '
        'shows the Server address to type.',
    'Tap + and type a friend\'s email to add them. They need an account too.',
    'Tap a contact to open the chat, or use the search box to find one.',
    'One tick: the server has your message. Two ticks: it reached them. '
        'A clock: it waits for the connection and sends by itself.',
    'Long-press a message to reply to it or copy it.',
    'Attach shares a sign card from the dictionary or a saved phrase.',
    'The call buttons in a chat start a voice or video call. Both of you '
        'need the app open.',
    'In a call, your signs fill the draft: check it, then tap Confirm & '
        'Share. "Caption my voice" shows what you say on their screen.',
  ],
  'alerts': [
    'Start listening and ASL Coms watches for the sounds below on every '
        'tab, while the app is open.',
    'A sound it hears flashes the screen and buzzes the phone.',
    'Switch off the sounds you do not want to be warned about.',
    'Vibration strength and Flash speed change how an alert feels.',
    'Test alert shows the flashing screen for the sound you pick.',
    'Recent sounds keeps the last 50 alerts. Clear log empties the list.',
  ],
  'translate': [
    'Press Start and sign letters inside the square. Hold each one still '
        'until the bar fills and the letter is typed.',
    'Relax your hand between two same letters, like the LL of HELLO.',
    'The Space and Delete signs add a space or remove the last letter.',
    'No camera? Tap letters on the demo strip, then Accept letter.',
    'Speak reads your message aloud. The microphone writes down the reply.',
    'Tap a word suggestion to finish the word you are spelling.',
    'Show large turns your message into a full screen page to show someone.',
  ],
  'learn': [
    'Lessons walk you through the alphabet, greetings and everyday words.',
    'Swipe a lesson left or right, or use the Previous and Next buttons.',
    'Quiz asks five questions. Intermediate uses look-alike signs.',
    'Camera Practice checks your hand: turn the camera on and sign the '
        'letter shown.',
    'Progress shows your best score and the signs you get wrong most.',
  ],
  'sos': [
    'The red badge at the top shows the ID badge text from your Profile.',
    'Tap a quick phrase, or type your own message in the box.',
    'Flip 180° turns the message upside down for the person facing you.',
    'Full screen shows the message as large as the phone allows.',
    'Speak reads the message aloud for a hearing person nearby.',
    'Emergency opens the dialler for 1122 or 15, or a text to your '
        'emergency contact, ready to send.',
    'Save phrase keeps a message under the Saved chip. Long-press a saved '
        'phrase to delete it.',
  ],
  'profile': [
    'Your name and hearing status appear at the top of this page.',
    'The ID badge text is what the SOS page will show to other people.',
    'An emergency contact phone also needs a contact name.',
    'Speech language and rate change the voice of Speak and Read aloud.',
    'Tap Save profile to keep your changes. They stay after the app closes.',
  ],
};

/// Returns the tips of one page. Every page has its own tips; the fallback
/// line is only there so a new page can never show an empty dialog.
List<String> quickHelpTipsFor(String pageKey) {
  List<String>? tips = quickHelpTips[pageKey];
  if (tips != null) {
    return tips;
  }
  return ['Tap the buttons on this page to try them out.'];
}
