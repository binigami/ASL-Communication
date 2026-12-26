// What the dictionary says about each sign: the handshape notes, the steps
// to make it, and how to tell look-alike letters apart. The descriptions
// follow standard American Sign Language as it is taught to beginners; a
// right-handed signer is assumed (left-handed signers mirror everything).
//
// The letters are one handshape each, so their steps describe the shape.
// The words move, so they get three steps, which the dictionary's frame
// viewer plays one after another.

/// Handshape notes and steps of one sign.
class SignContent {
  const SignContent(this.notes, this.steps);

  /// One or two sentences about the handshape, position and movement.
  final String notes;

  /// The steps to make the sign, in order.
  final List<String> steps;
}

/// The 26 letters of the ASL manual alphabet, keyed by lower-case letter.
const Map<String, SignContent> letterContent = {
  'a': SignContent(
    'A closed fist with the thumb resting straight up against the side of '
    'the index finger. Palm faces forward.',
    [
      'Close your fingers into a fist.',
      'Rest your thumb along the side of your index finger, pointing up.',
    ],
  ),
  'b': SignContent(
    'A flat hand: four fingers straight up and together, thumb folded '
    'across the palm. Palm faces forward.',
    [
      'Hold your four fingers straight up, touching each other.',
      'Fold your thumb across your palm.',
    ],
  ),
  'c': SignContent(
    'The fingers and thumb curve together to make the shape of the letter '
    'C, seen from the side. Palm faces sideways.',
    [
      'Curve your fingers together as if holding a cup.',
      'Curve your thumb under them, leaving an opening like a C.',
    ],
  ),
  'd': SignContent(
    'The index finger points straight up; the other fingertips touch the '
    'thumb, making a round shape like the bowl of a D.',
    [
      'Point your index finger straight up.',
      'Touch the tips of your middle, ring and little fingers to your thumb.',
    ],
  ),
  'e': SignContent(
    'All four fingers bend down at the knuckles so their tips rest on the '
    'thumb, which is tucked across the palm.',
    [
      'Tuck your thumb across your palm.',
      'Bend all four fingers down so the fingertips rest on the thumb.',
    ],
  ),
  'f': SignContent(
    'The thumb and index finger touch to make a circle; the other three '
    'fingers stay up and slightly apart.',
    [
      'Touch the tip of your index finger to the tip of your thumb.',
      'Hold your middle, ring and little fingers up and spread.',
    ],
  ),
  'g': SignContent(
    'The index finger and the thumb point sideways, parallel to each '
    'other, with the palm facing you. The other fingers are closed.',
    [
      'Close your hand and turn the palm towards you.',
      'Point your index finger and thumb sideways, a small gap between them.',
    ],
  ),
  'h': SignContent(
    'The index and middle fingers point sideways together, palm facing '
    'you; the thumb holds the other fingers down.',
    [
      'Turn your palm towards you.',
      'Point your index and middle fingers sideways, side by side.',
    ],
  ),
  'i': SignContent(
    'Only the little finger points up. The other fingers make a fist with '
    'the thumb across them.',
    [
      'Make a fist with your thumb across your fingers.',
      'Lift your little finger straight up.',
    ],
  ),
  'j': SignContent(
    'Start with the I handshape, then draw the letter J in the air with '
    'the little finger by twisting the wrist.',
    [
      'Make the letter I: little finger up.',
      'Move the hand down and twist the wrist so the little finger draws a J.',
    ],
  ),
  'k': SignContent(
    'The index and middle fingers point up in a V, with the thumb touching '
    'the middle finger between them.',
    [
      'Hold your index and middle fingers up and apart.',
      'Place your thumb between them, touching the middle finger.',
    ],
  ),
  'l': SignContent(
    'The index finger points up and the thumb points out to the side, '
    'making an L. The other fingers are closed.',
    [
      'Point your index finger straight up.',
      'Stick your thumb straight out to the side.',
    ],
  ),
  'm': SignContent(
    'A fist with the thumb tucked under the first three fingers (index, '
    'middle and ring), which fold over it.',
    [
      'Fold your index, middle and ring fingers down over your thumb.',
      'The thumb tip peeks out between the ring and little fingers.',
    ],
  ),
  'n': SignContent(
    'Like M, but the thumb is tucked under only the first two fingers '
    '(index and middle).',
    [
      'Fold your index and middle fingers down over your thumb.',
      'The thumb tip peeks out between the middle and ring fingers.',
    ],
  ),
  'o': SignContent(
    'All the fingertips curve round to touch the thumb tip, making the '
    'round shape of an O.',
    [
      'Curve all your fingers.',
      'Touch every fingertip to your thumb tip, leaving a round opening.',
    ],
  ),
  'p': SignContent(
    'The K handshape turned so the middle finger points down: index points '
    'forward, middle finger down, thumb between them.',
    ['Make the letter K.', 'Turn your wrist so the middle finger points down.'],
  ),
  'q': SignContent(
    'The G handshape pointing down: the index finger and thumb point '
    'towards the floor.',
    [
      'Make the letter G.',
      'Turn your wrist so the index finger and thumb point down.',
    ],
  ),
  'r': SignContent(
    'The index and middle fingers point up and cross, the middle finger '
    'over the index finger.',
    [
      'Hold your index and middle fingers up.',
      'Cross the middle finger over the index finger.',
    ],
  ),
  's': SignContent(
    'A closed fist with the thumb wrapped across the front of the fingers.',
    [
      'Close your fingers into a fist.',
      'Wrap your thumb across the front of your fingers.',
    ],
  ),
  't': SignContent(
    'A fist with the thumb tucked between the index and middle fingers, '
    'its tip just showing.',
    [
      'Close your hand.',
      'Tuck your thumb between your index and middle fingers.',
    ],
  ),
  'u': SignContent(
    'The index and middle fingers point straight up, pressed together. The '
    'thumb holds the other fingers down.',
    [
      'Hold your index and middle fingers straight up.',
      'Keep them touching each other.',
    ],
  ),
  'v': SignContent(
    'The index and middle fingers point up and spread apart, like a '
    'victory sign.',
    [
      'Hold your index and middle fingers straight up.',
      'Spread them apart into a V.',
    ],
  ),
  'w': SignContent(
    'The index, middle and ring fingers point up and spread; the thumb '
    'holds the little finger down.',
    [
      'Hold your index, middle and ring fingers up and spread.',
      'Hold your little finger down with your thumb.',
    ],
  ),
  'x': SignContent(
    'The index finger bends into a hook; the other fingers are closed in a '
    'fist.',
    ['Make a fist.', 'Raise your index finger and bend it into a hook.'],
  ),
  'y': SignContent(
    'The thumb and the little finger stick out; the three middle fingers '
    'are folded down.',
    [
      'Fold down your index, middle and ring fingers.',
      'Stick out your thumb and little finger.',
    ],
  ),
  'z': SignContent(
    'The index finger points forward and draws the letter Z in the air.',
    [
      'Point your index finger forward.',
      'Draw a Z in the air: across, diagonally down, and across again.',
    ],
  ),
};

/// The 20 words, keyed by sign id. Each has three steps for the frame
/// viewer of the dictionary.
const Map<String, SignContent> wordContent = {
  'hello': SignContent(
    'A flat hand starts at the side of the forehead and moves outward, '
    'like a small salute.',
    [
      'Hold your hand flat, fingers together.',
      'Touch your fingertips to the side of your forehead.',
      'Move the hand forward and out, away from your head.',
    ],
  ),
  'good_morning': SignContent(
    'Two signs: GOOD (flat hand from the chin down onto the other palm) '
    'then MORNING (a flat hand rising like the sun from the crook of '
    'the other arm).',
    [
      'GOOD: touch your flat fingertips to your chin.',
      'Bring the hand down to rest on your other, upturned palm.',
      'MORNING: hold your other arm across your body and raise your flat '
          'hand up from its elbow, like the sun rising.',
    ],
  ),
  'goodbye': SignContent(
    'An open hand, palm out, folds its fingers down and up a few times: a '
    'wave.',
    [
      'Raise your open hand, palm facing the other person.',
      'Bend your fingers down together.',
      'Straighten them again, and repeat once or twice.',
    ],
  ),
  'thank_you': SignContent(
    'A flat hand starts at the chin and moves forward and down towards the '
    'person you thank. Smile while you sign it.',
    [
      'Hold your hand flat, fingers together.',
      'Touch your fingertips to your chin.',
      'Move the hand forward and down towards the other person.',
    ],
  ),
  'please': SignContent('A flat hand rubs a circle on the chest.', [
    'Hold your hand flat.',
    'Place it on the middle of your chest.',
    'Rub a small circle, clockwise as you see it.',
  ]),
  'sorry': SignContent(
    'A fist (the A handshape) rubs a circle on the chest, with a sorry '
    'expression.',
    [
      'Make the A handshape: a fist, thumb up the side.',
      'Place it on the middle of your chest.',
      'Rub a small circle, with a sorry look on your face.',
    ],
  ),
  'yes': SignContent(
    'A fist (the S handshape) nods up and down at the wrist, like a head '
    'nodding.',
    [
      'Make a fist with the thumb across the fingers.',
      'Bend the wrist so the fist nods down.',
      'Lift it and nod again.',
    ],
  ),
  'no': SignContent(
    'The index and middle fingers snap shut onto the thumb, like a mouth '
    'closing.',
    [
      'Hold your index and middle fingers out together, thumb open below.',
      'Snap the two fingers down onto the thumb.',
      'Open and snap once more.',
    ],
  ),
  'help': SignContent(
    'A thumbs-up fist rests on the flat palm of the other hand, and both '
    'hands lift together.',
    [
      'Make a fist with your thumb pointing up.',
      'Rest it on your other hand, held flat with the palm up.',
      'Lift both hands up together.',
    ],
  ),
  'water': SignContent(
    'The W handshape taps the chin twice with the index finger.',
    [
      'Make the letter W: three fingers up and spread.',
      'Turn the palm sideways and bring the index finger to your chin.',
      'Tap the chin twice.',
    ],
  ),
  'eat': SignContent(
    'The fingertips gather on the thumb (a flat O) and tap the lips, as if '
    'putting food in the mouth.',
    [
      'Bring all your fingertips together onto your thumb.',
      'Raise the hand to your mouth.',
      'Tap your lips with the fingertips twice.',
    ],
  ),
  'bathroom': SignContent(
    'The T handshape shakes side to side in front of the body.',
    [
      'Make the letter T: thumb tucked between index and middle fingers.',
      'Hold it in front of your shoulder, palm forward.',
      'Shake it from side to side a few times.',
    ],
  ),
  'doctor': SignContent(
    'The fingertips tap the inside of the other wrist, where a doctor '
    'checks the pulse.',
    [
      'Hold your other hand palm up.',
      'Bend your fingers into the letter M or D.',
      'Tap the inside of the other wrist twice.',
    ],
  ),
  'name': SignContent(
    'Both hands make the H handshape and cross; the top fingers tap the '
    'bottom fingers twice.',
    [
      'Make the letter H with both hands: two fingers out together.',
      'Cross them, making an X shape.',
      'Tap the top fingers on the bottom fingers twice.',
    ],
  ),
  'friend': SignContent(
    'The two index fingers hook together, then turn over and hook again '
    'the other way.',
    [
      'Bend both index fingers into hooks.',
      'Hook the top one over the bottom one.',
      'Turn the hands over and hook them again the other way.',
    ],
  ),
  'family': SignContent(
    'Both hands make the F handshape; they start touching and circle '
    'outward until the little fingers meet, drawing a circle of people.',
    [
      'Make the letter F with both hands, palms facing forward.',
      'Touch the two thumbs and index fingers together.',
      'Circle the hands outward and round until the little fingers touch.',
    ],
  ),
  'where': SignContent(
    'The index finger points up and wags side to side, with the eyebrows '
    'pulled down as for every WH question.',
    [
      'Point your index finger up, palm forward.',
      'Shake it gently from side to side.',
      'Pull your eyebrows down to show it is a question.',
    ],
  ),
  'what': SignContent(
    'Both open hands, palms up, shake slightly side to side, with the '
    'eyebrows pulled down.',
    [
      'Hold both hands open in front of you, palms up.',
      'Shake them slightly from side to side.',
      'Pull your eyebrows down to show it is a question.',
    ],
  ),
  'deaf': SignContent(
    'The index finger touches near the ear, then near the mouth.',
    [
      'Point your index finger.',
      'Touch it just in front of your ear.',
      'Move it down to touch the corner of your mouth.',
    ],
  ),
  'understand': SignContent(
    'A fist near the forehead flicks the index finger up, like an idea '
    'switching on.',
    [
      'Make a fist with the thumb holding the index finger down.',
      'Hold it beside your forehead.',
      'Flick the index finger up.',
    ],
  ),
};

/// How to tell two look-alike letters apart, keyed by the two ids in
/// alphabetical order joined with '+', for example 'm+n'.
const Map<String, String> compareNotes = {
  'm+n':
      'Count the fingers over the thumb: M folds three fingers over it, N '
      'only two.',
  'a+s':
      'Look at the thumb: in A it stands up along the side of the fist, in '
      'S it wraps across the front of the fingers.',
  'a+e':
      'In A the fingers make a tight fist and the thumb is at the side; in '
      'E the fingers bend over and rest on a thumb tucked across the palm.',
  'e+s':
      'In S the thumb wraps over the front of the fingers; in E the '
      'fingertips rest on top of the thumb.',
  's+t':
      'In S the thumb wraps across the fingers; in T it is tucked between '
      'the index and middle fingers.',
  'm+t':
      'In T the thumb tucks behind one finger (the index); in M it hides '
      'under three.',
  'n+t':
      'In T the thumb tucks behind the index finger only; in N it hides '
      'under the index and middle fingers.',
  'a+m':
      'In A the thumb stays outside along the fist; in M it is hidden '
      'under three fingers.',
  'u+v': 'Both raise two fingers: in U they touch, in V they spread apart.',
  'r+u':
      'Both raise two fingers: in R they cross, in U they lie side by '
      'side.',
  'r+v': 'In R the two fingers cross; in V they spread apart.',
  'k+p':
      'The same handshape: K points up, P is turned so the middle finger '
      'points down.',
  'g+q': 'The same handshape: G points sideways, Q points down.',
  'g+h':
      'G points with one finger (the index), H with two (index and '
      'middle).',
  'h+q': 'H points two fingers sideways; Q points the index and thumb down.',
  'i+j':
      'J starts as I but moves: the little finger draws a J in the air. I '
      'stays still.',
  'd+z':
      'Both use the index finger: D holds it still with the other '
      'fingertips on the thumb; Z draws the letter Z in the air.',
  'c+o':
      'In C the fingers and thumb stay apart in a curve; in O the '
      'fingertips touch the thumb to close the circle.',
};

/// Returns how to tell two signs apart, or a general hint when there is no
/// note for that pair.
String compareNoteFor(String firstId, String secondId) {
  List<String> ids = [firstId, secondId]..sort();
  String? note = compareNotes['${ids[0]}+${ids[1]}'];
  if (note != null) {
    return note;
  }
  return 'Compare the two handshapes above: check which fingers are up, '
      'where the thumb is, and whether the hand moves.';
}
