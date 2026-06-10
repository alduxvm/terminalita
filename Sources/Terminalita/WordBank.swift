/// Bilingual vocabulary revealed as "decrypted files" after ACCESS GRANTED.
/// Add or remove entries freely — emoji render as the picture, so the app
/// needs no image assets and stays fully offline.
struct Word {
    let emoji: String
    let english: String
    let spanish: String
}

enum WordBank {
    static let all: [Word] = [
        // Animals
        Word(emoji: "🐱", english: "Cat", spanish: "Gato"),
        Word(emoji: "🐶", english: "Dog", spanish: "Perro"),
        Word(emoji: "🦁", english: "Lion", spanish: "León"),
        Word(emoji: "🐯", english: "Tiger", spanish: "Tigre"),
        Word(emoji: "🐘", english: "Elephant", spanish: "Elefante"),
        Word(emoji: "🐵", english: "Monkey", spanish: "Mono"),
        Word(emoji: "🐴", english: "Horse", spanish: "Caballo"),
        Word(emoji: "🐮", english: "Cow", spanish: "Vaca"),
        Word(emoji: "🐷", english: "Pig", spanish: "Cerdo"),
        Word(emoji: "🦆", english: "Duck", spanish: "Pato"),
        Word(emoji: "🦉", english: "Owl", spanish: "Búho"),
        Word(emoji: "🐟", english: "Fish", spanish: "Pez"),
        Word(emoji: "🐋", english: "Whale", spanish: "Ballena"),
        Word(emoji: "🐬", english: "Dolphin", spanish: "Delfín"),
        Word(emoji: "🐢", english: "Turtle", spanish: "Tortuga"),
        Word(emoji: "🐸", english: "Frog", spanish: "Rana"),
        Word(emoji: "🦋", english: "Butterfly", spanish: "Mariposa"),
        Word(emoji: "🐝", english: "Bee", spanish: "Abeja"),
        Word(emoji: "🐻", english: "Bear", spanish: "Oso"),
        Word(emoji: "🦊", english: "Fox", spanish: "Zorro"),
        Word(emoji: "🐰", english: "Rabbit", spanish: "Conejo"),
        Word(emoji: "🐭", english: "Mouse", spanish: "Ratón"),
        Word(emoji: "🐧", english: "Penguin", spanish: "Pingüino"),
        Word(emoji: "🐼", english: "Panda", spanish: "Panda"),
        Word(emoji: "🦒", english: "Giraffe", spanish: "Jirafa"),
        Word(emoji: "🦓", english: "Zebra", spanish: "Cebra"),
        Word(emoji: "🦖", english: "Dinosaur", spanish: "Dinosaurio"),
        Word(emoji: "🦄", english: "Unicorn", spanish: "Unicornio"),
        // Food
        Word(emoji: "🍎", english: "Apple", spanish: "Manzana"),
        Word(emoji: "🍌", english: "Banana", spanish: "Plátano"),
        Word(emoji: "🍓", english: "Strawberry", spanish: "Fresa"),
        Word(emoji: "🍉", english: "Watermelon", spanish: "Sandía"),
        Word(emoji: "🍕", english: "Pizza", spanish: "Pizza"),
        Word(emoji: "🎂", english: "Cake", spanish: "Pastel"),
        Word(emoji: "🍦", english: "Ice cream", spanish: "Helado"),
        // Objects & nature
        Word(emoji: "⭐", english: "Star", spanish: "Estrella"),
        Word(emoji: "🌙", english: "Moon", spanish: "Luna"),
        Word(emoji: "☀️", english: "Sun", spanish: "Sol"),
        Word(emoji: "🚀", english: "Rocket", spanish: "Cohete"),
        Word(emoji: "🚗", english: "Car", spanish: "Coche"),
        Word(emoji: "🚂", english: "Train", spanish: "Tren"),
        Word(emoji: "✈️", english: "Airplane", spanish: "Avión"),
        Word(emoji: "⛵", english: "Boat", spanish: "Barco"),
        Word(emoji: "🚲", english: "Bicycle", spanish: "Bicicleta"),
        Word(emoji: "📚", english: "Book", spanish: "Libro"),
        Word(emoji: "✏️", english: "Pencil", spanish: "Lápiz"),
        Word(emoji: "🎸", english: "Guitar", spanish: "Guitarra"),
        Word(emoji: "⚽", english: "Ball", spanish: "Pelota"),
        Word(emoji: "🤖", english: "Robot", spanish: "Robot"),
        Word(emoji: "🌳", english: "Tree", spanish: "Árbol"),
        Word(emoji: "🌸", english: "Flower", spanish: "Flor"),
        Word(emoji: "🏠", english: "House", spanish: "Casa"),
        Word(emoji: "🔑", english: "Key", spanish: "Llave"),
        Word(emoji: "⏰", english: "Clock", spanish: "Reloj"),
        Word(emoji: "☂️", english: "Umbrella", spanish: "Paraguas"),
        Word(emoji: "🌈", english: "Rainbow", spanish: "Arcoíris"),
        Word(emoji: "💻", english: "Computer", spanish: "Computadora"),
    ]
}
