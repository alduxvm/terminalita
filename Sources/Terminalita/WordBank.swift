/// Multilingual vocabulary revealed as "decrypted files" after ACCESS
/// GRANTED. Add or remove entries freely — emoji render as the picture,
/// so the app needs no image assets and stays fully offline. Which
/// languages are shown and spoken is chosen in the ⌘, preferences.
struct Word {
    let emoji: String
    /// Language id (see Languages.all) → name in that language.
    let names: [String: String]
}

/// Randomly chooses words while keeping recently shown cards out of the
/// candidate pool. With the full word bank, five different cards must appear
/// before the same word can be selected again.
struct WordPicker {
    private let minimumRepeatGap: Int
    private var recentEmojis: [String] = []

    init(minimumRepeatGap: Int = 5) {
        self.minimumRepeatGap = max(0, minimumRepeatGap)
    }

    mutating func next(from words: [Word]) -> Word? {
        guard !words.isEmpty else { return nil }

        // A smaller custom word bank still needs at least one eligible card.
        let effectiveGap = min(minimumRepeatGap, words.count - 1)
        if recentEmojis.count > effectiveGap {
            recentEmojis.removeFirst(recentEmojis.count - effectiveGap)
        }

        let eligible = words.filter { !recentEmojis.contains($0.emoji) }
        guard let word = eligible.randomElement() ?? words.randomElement() else {
            return nil
        }

        recentEmojis.append(word.emoji)
        if recentEmojis.count > effectiveGap {
            recentEmojis.removeFirst(recentEmojis.count - effectiveGap)
        }
        return word
    }
}

private func w(
    _ emoji: String, es: String, en: String, fr: String,
    de: String, it: String, pt: String
) -> Word {
    Word(emoji: emoji, names: ["es": es, "en": en, "fr": fr, "de": de, "it": it, "pt": pt])
}

enum WordBank {
    static let all: [Word] = [
        // Animals
        w("🐱", es: "Gato", en: "Cat", fr: "Chat", de: "Katze", it: "Gatto", pt: "Gato"),
        w("🐶", es: "Perro", en: "Dog", fr: "Chien", de: "Hund", it: "Cane", pt: "Cachorro"),
        w("🦁", es: "León", en: "Lion", fr: "Lion", de: "Löwe", it: "Leone", pt: "Leão"),
        w("🐯", es: "Tigre", en: "Tiger", fr: "Tigre", de: "Tiger", it: "Tigre", pt: "Tigre"),
        w("🐘", es: "Elefante", en: "Elephant", fr: "Éléphant", de: "Elefant", it: "Elefante", pt: "Elefante"),
        w("🐵", es: "Mono", en: "Monkey", fr: "Singe", de: "Affe", it: "Scimmia", pt: "Macaco"),
        w("🐴", es: "Caballo", en: "Horse", fr: "Cheval", de: "Pferd", it: "Cavallo", pt: "Cavalo"),
        w("🐮", es: "Vaca", en: "Cow", fr: "Vache", de: "Kuh", it: "Mucca", pt: "Vaca"),
        w("🐷", es: "Cerdo", en: "Pig", fr: "Cochon", de: "Schwein", it: "Maiale", pt: "Porco"),
        w("🦆", es: "Pato", en: "Duck", fr: "Canard", de: "Ente", it: "Anatra", pt: "Pato"),
        w("🦉", es: "Búho", en: "Owl", fr: "Hibou", de: "Eule", it: "Gufo", pt: "Coruja"),
        w("🐟", es: "Pez", en: "Fish", fr: "Poisson", de: "Fisch", it: "Pesce", pt: "Peixe"),
        w("🐋", es: "Ballena", en: "Whale", fr: "Baleine", de: "Wal", it: "Balena", pt: "Baleia"),
        w("🐬", es: "Delfín", en: "Dolphin", fr: "Dauphin", de: "Delfin", it: "Delfino", pt: "Golfinho"),
        w("🐢", es: "Tortuga", en: "Turtle", fr: "Tortue", de: "Schildkröte", it: "Tartaruga", pt: "Tartaruga"),
        w("🐸", es: "Rana", en: "Frog", fr: "Grenouille", de: "Frosch", it: "Rana", pt: "Sapo"),
        w("🦋", es: "Mariposa", en: "Butterfly", fr: "Papillon", de: "Schmetterling", it: "Farfalla", pt: "Borboleta"),
        w("🐝", es: "Abeja", en: "Bee", fr: "Abeille", de: "Biene", it: "Ape", pt: "Abelha"),
        w("🐻", es: "Oso", en: "Bear", fr: "Ours", de: "Bär", it: "Orso", pt: "Urso"),
        w("🦊", es: "Zorro", en: "Fox", fr: "Renard", de: "Fuchs", it: "Volpe", pt: "Raposa"),
        w("🐰", es: "Conejo", en: "Rabbit", fr: "Lapin", de: "Kaninchen", it: "Coniglio", pt: "Coelho"),
        w("🐭", es: "Ratón", en: "Mouse", fr: "Souris", de: "Maus", it: "Topo", pt: "Rato"),
        w("🐧", es: "Pingüino", en: "Penguin", fr: "Pingouin", de: "Pinguin", it: "Pinguino", pt: "Pinguim"),
        w("🐼", es: "Panda", en: "Panda", fr: "Panda", de: "Panda", it: "Panda", pt: "Panda"),
        w("🦒", es: "Jirafa", en: "Giraffe", fr: "Girafe", de: "Giraffe", it: "Giraffa", pt: "Girafa"),
        w("🦓", es: "Cebra", en: "Zebra", fr: "Zèbre", de: "Zebra", it: "Zebra", pt: "Zebra"),
        w("🦖", es: "Dinosaurio", en: "Dinosaur", fr: "Dinosaure", de: "Dinosaurier", it: "Dinosauro", pt: "Dinossauro"),
        w("🦄", es: "Unicornio", en: "Unicorn", fr: "Licorne", de: "Einhorn", it: "Unicorno", pt: "Unicórnio"),
        // Food
        w("🍎", es: "Manzana", en: "Apple", fr: "Pomme", de: "Apfel", it: "Mela", pt: "Maçã"),
        w("🍌", es: "Plátano", en: "Banana", fr: "Banane", de: "Banane", it: "Banana", pt: "Banana"),
        w("🍓", es: "Fresa", en: "Strawberry", fr: "Fraise", de: "Erdbeere", it: "Fragola", pt: "Morango"),
        w("🍉", es: "Sandía", en: "Watermelon", fr: "Pastèque", de: "Wassermelone", it: "Anguria", pt: "Melancia"),
        w("🍕", es: "Pizza", en: "Pizza", fr: "Pizza", de: "Pizza", it: "Pizza", pt: "Pizza"),
        w("🎂", es: "Pastel", en: "Cake", fr: "Gâteau", de: "Kuchen", it: "Torta", pt: "Bolo"),
        w("🍦", es: "Helado", en: "Ice cream", fr: "Glace", de: "Eis", it: "Gelato", pt: "Sorvete"),
        // Objects & nature
        w("⭐", es: "Estrella", en: "Star", fr: "Étoile", de: "Stern", it: "Stella", pt: "Estrela"),
        w("🌙", es: "Luna", en: "Moon", fr: "Lune", de: "Mond", it: "Luna", pt: "Lua"),
        w("☀️", es: "Sol", en: "Sun", fr: "Soleil", de: "Sonne", it: "Sole", pt: "Sol"),
        w("🚀", es: "Cohete", en: "Rocket", fr: "Fusée", de: "Rakete", it: "Razzo", pt: "Foguete"),
        w("🚗", es: "Coche", en: "Car", fr: "Voiture", de: "Auto", it: "Macchina", pt: "Carro"),
        w("🚂", es: "Tren", en: "Train", fr: "Train", de: "Zug", it: "Treno", pt: "Trem"),
        w("✈️", es: "Avión", en: "Airplane", fr: "Avion", de: "Flugzeug", it: "Aereo", pt: "Avião"),
        w("⛵", es: "Barco", en: "Boat", fr: "Bateau", de: "Boot", it: "Barca", pt: "Barco"),
        w("🚲", es: "Bicicleta", en: "Bicycle", fr: "Vélo", de: "Fahrrad", it: "Bicicletta", pt: "Bicicleta"),
        w("📚", es: "Libro", en: "Book", fr: "Livre", de: "Buch", it: "Libro", pt: "Livro"),
        w("✏️", es: "Lápiz", en: "Pencil", fr: "Crayon", de: "Bleistift", it: "Matita", pt: "Lápis"),
        w("🎸", es: "Guitarra", en: "Guitar", fr: "Guitare", de: "Gitarre", it: "Chitarra", pt: "Violão"),
        w("⚽", es: "Pelota", en: "Ball", fr: "Ballon", de: "Ball", it: "Palla", pt: "Bola"),
        w("🤖", es: "Robot", en: "Robot", fr: "Robot", de: "Roboter", it: "Robot", pt: "Robô"),
        w("🌳", es: "Árbol", en: "Tree", fr: "Arbre", de: "Baum", it: "Albero", pt: "Árvore"),
        w("🌸", es: "Flor", en: "Flower", fr: "Fleur", de: "Blume", it: "Fiore", pt: "Flor"),
        w("🏠", es: "Casa", en: "House", fr: "Maison", de: "Haus", it: "Casa", pt: "Casa"),
        w("🔑", es: "Llave", en: "Key", fr: "Clé", de: "Schlüssel", it: "Chiave", pt: "Chave"),
        w("⏰", es: "Reloj", en: "Clock", fr: "Horloge", de: "Uhr", it: "Orologio", pt: "Relógio"),
        w("☂️", es: "Paraguas", en: "Umbrella", fr: "Parapluie", de: "Regenschirm", it: "Ombrello", pt: "Guarda-chuva"),
        w("🌈", es: "Arcoíris", en: "Rainbow", fr: "Arc-en-ciel", de: "Regenbogen", it: "Arcobaleno", pt: "Arco-íris"),
        w("💻", es: "Computadora", en: "Computer", fr: "Ordinateur", de: "Computer", it: "Computer", pt: "Computador"),
    ]
}
