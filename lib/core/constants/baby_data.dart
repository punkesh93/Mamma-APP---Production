class BabyWeekData {
  final String fruit;
  final String emoji;
  final double lengthCm;
  final int weightGrams;
  final String milestone;

  const BabyWeekData({
    required this.fruit,
    this.emoji = "👶",
    required this.lengthCm,
    required this.weightGrams,
    required this.milestone,
  });

  int get weightG => weightGrams;
}

typedef BabyData = BabyWeekData;

const Map<int, BabyWeekData> babySizes = {
  4: BabyWeekData(fruit: "poppy seed", lengthCm: 0.1, weightGrams: 0, milestone: "Blastocyst implants in the uterus"),
  5: BabyWeekData(fruit: "sesame seed", lengthCm: 0.2, weightGrams: 0, milestone: "Heart starts beating for the first time"),
  6: BabyWeekData(fruit: "lentil", lengthCm: 0.5, weightGrams: 0, milestone: "Tiny facial features begin to form"),
  7: BabyWeekData(fruit: "blueberry", lengthCm: 1.2, weightGrams: 0, milestone: "Tiny hands and feet are developing"),
  8: BabyWeekData(fruit: "raspberry", lengthCm: 1.6, weightGrams: 1, milestone: "Major organs are all in place"),
  9: BabyWeekData(fruit: "green olive", lengthCm: 2.3, weightGrams: 2, milestone: "Muscles are beginning to form"),
  10: BabyWeekData(fruit: "prune", lengthCm: 3.1, weightGrams: 4, milestone: "Vital organs are becoming functional"),
  11: BabyWeekData(fruit: "lime", lengthCm: 4.1, weightGrams: 7, milestone: "Baby starts making tiny movements"),
  12: BabyWeekData(fruit: "plum", lengthCm: 5.4, weightGrams: 14, milestone: "Reflexes like swallowing appear"),
  13: BabyWeekData(fruit: "pea pod", lengthCm: 7.4, weightGrams: 23, milestone: "Unique fingerprints are forming"),
  14: BabyWeekData(fruit: "lemon", lengthCm: 8.7, weightGrams: 43, milestone: "Baby might be sucking their thumb"),
  15: BabyWeekData(fruit: "apple", lengthCm: 10.1, weightGrams: 70, milestone: "Bones are beginning to harden"),
  16: BabyWeekData(fruit: "avocado", lengthCm: 11.6, weightGrams: 100, milestone: "Hearing develops — baby can hear you"),
  17: BabyWeekData(fruit: "pomegranate", lengthCm: 13.0, weightGrams: 140, milestone: "Protective fat layers are forming"),
  18: BabyWeekData(fruit: "sweet potato", lengthCm: 14.2, weightGrams: 190, milestone: "Moving much more actively now"),
  19: BabyWeekData(fruit: "mango", lengthCm: 15.3, weightGrams: 240, milestone: "All five senses are developing fast"),
  20: BabyWeekData(fruit: "banana", lengthCm: 16.4, weightGrams: 300, milestone: "Halfway there! Vitality is peaking"),
  21: BabyWeekData(fruit: "carrot", lengthCm: 26.7, weightGrams: 360, milestone: "Swallowing amniotic fluid daily"),
  22: BabyWeekData(fruit: "papaya", lengthCm: 27.8, weightGrams: 430, milestone: "Eyes and eyebrows are forming"),
  23: BabyWeekData(fruit: "grapefruit", lengthCm: 28.9, weightGrams: 500, milestone: "Lungs start practicing breathing"),
  24: BabyWeekData(fruit: "corn", lengthCm: 30.0, weightGrams: 600, milestone: "Important viability milestone reached"),
  25: BabyWeekData(fruit: "cauliflower", lengthCm: 34.6, weightGrams: 660, milestone: "Baby's hair starts to grow"),
  26: BabyWeekData(fruit: "kale", lengthCm: 35.6, weightGrams: 760, milestone: "Eyes are opening for the first time"),
  27: BabyWeekData(fruit: "lettuce", lengthCm: 36.6, weightGrams: 875, milestone: "Dreaming starts in the brain"),
  28: BabyWeekData(fruit: "eggplant", lengthCm: 37.6, weightGrams: 1000, milestone: "Eyelashes and eyebrows fully form"),
  29: BabyWeekData(fruit: "acorn squash", lengthCm: 38.6, weightGrams: 1150, milestone: "Brain is developing rapidly now"),
  30: BabyWeekData(fruit: "cabbage", lengthCm: 39.9, weightGrams: 1300, milestone: "Temperature regulation develops"),
  31: BabyWeekData(fruit: "coconut", lengthCm: 41.1, weightGrams: 1500, milestone: "All five senses are fully functional"),
  32: BabyWeekData(fruit: "jicama", lengthCm: 42.4, weightGrams: 1700, milestone: "Practicing breathing movements"),
  33: BabyWeekData(fruit: "pineapple", lengthCm: 43.7, weightGrams: 1900, milestone: "Immune system is building up"),
  34: BabyWeekData(fruit: "cantaloupe", lengthCm: 45.0, weightGrams: 2150, milestone: "Lungs are almost fully developed"),
  35: BabyWeekData(fruit: "honeydew", lengthCm: 46.2, weightGrams: 2380, milestone: "Rapid weight gain phase starts"),
  36: BabyWeekData(fruit: "romaine lettuce", lengthCm: 47.4, weightGrams: 2600, milestone: "Shedding the fine downy hair"),
  37: BabyWeekData(fruit: "swiss chard", lengthCm: 48.6, weightGrams: 2850, milestone: "Considered early term now"),
  38: BabyWeekData(fruit: "leek", lengthCm: 49.8, weightGrams: 3000, milestone: "Firm grasp has now developed"),
  39: BabyWeekData(fruit: "watermelon", lengthCm: 50.7, weightGrams: 3300, milestone: "Full term reach — ready to meet you!"),
  40: BabyWeekData(fruit: "pumpkin", lengthCm: 51.2, weightGrams: 3400, milestone: "Happy birthday, little one!"),
};
