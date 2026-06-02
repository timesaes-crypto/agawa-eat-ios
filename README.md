# AGAWA EAT — iOS (SwiftUI)

Version **iPhone** native de l'application AGAWA EAT, migrée depuis l'app Android
(Kotlin / Jetpack Compose). Elle réutilise **le même backend Firebase** que l'app
Android (projet `kameat-food`, région `europe-west1`) : Auth, Firestore, Cloud
Functions, Storage, Messaging. Aucune donnée n'est dupliquée — les deux apps
partagent la même base.

> Plateforme cible : iPhone, iOS 16+ • UI : SwiftUI • Archi : MVVM (ObservableObject)
> Thème : noir & or premium, dark mode permanent, accents afro.

---

## 1. Prérequis (sur un Mac)

- **macOS** + **Xcode 15+**
- **XcodeGen** (génère le projet `.xcodeproj`) :
  ```bash
  brew install xcodegen
  ```
- Un compte développeur Apple (pour signer / tester sur appareil).

## 2. Générer le projet Xcode

Depuis le dossier `iphone/` :

```bash
cd "iphone"
xcodegen generate
open AgawaEat.xcodeproj
```

XcodeGen lit `project.yml`, crée le projet et résout automatiquement les
dépendances Swift Package Manager :

| Paquet | Produits utilisés |
|--------|-------------------|
| firebase-ios-sdk | FirebaseAuth, FirebaseFirestore, FirebaseFunctions, FirebaseMessaging, FirebaseStorage, FirebaseAnalytics |
| GoogleSignIn-iOS  | GoogleSignIn, GoogleSignInSwift |
| stripe-ios        | StripePaymentSheet |

> Au premier ouverture, Xcode télécharge les paquets (File ▸ Packages ▸ Resolve).

## 3. Configurer Firebase (iOS)

Le backend existe déjà (`kameat-food`). Il faut **enregistrer une app iOS** dans
ce projet et récupérer son fichier de config :

1. [Console Firebase](https://console.firebase.google.com/) → projet **kameat-food**
2. ⚙️ Paramètres du projet → *Vos applications* → **Ajouter une app** → **iOS**
3. **Bundle ID** : `com.kameatfood.app` (identique à Android — OK, Firebase gère
   Android et iOS séparément sous le même projet)
4. Télécharger **`GoogleService-Info.plist`**
5. Le placer dans `AgawaEat/Resources/GoogleService-Info.plist`
   (remplacer/supprimer le `GoogleService-Info.SAMPLE.plist` qui n'est qu'un modèle)
6. Dans la console Firebase → **Authentication** → activer **Google** et
   **Téléphone** (déjà actifs pour Android, à vérifier pour iOS).

### Google Sign-In (URL scheme)
Ouvrir le `GoogleService-Info.plist` téléchargé, copier la valeur de
`REVERSED_CLIENT_ID`, puis la coller dans `AgawaEat/Resources/Info.plist` à la
place de `com.googleusercontent.apps.REPLACE_WITH_REVERSED_CLIENT_ID`.

### Notifications push (FCM)
Pour les notifications réelles, configurer une **clé APNs** dans
Firebase → Cloud Messaging → *Apple app configuration* (nécessite un compte
Apple Developer payant). L'app fonctionne sans, mais ne recevra pas de push.

## 4. Configurer Stripe

Dans `AgawaEat/Utils/AppConfig.swift`, remplacer `stripePublishableKey` par votre
vraie clé publique Stripe (`pk_test_…` ou `pk_live_…`). Les **Cloud Functions**
Stripe (`createStripePaymentIntent`) sont déjà déployées côté backend.
Pour Apple Pay, remplacer le `merchantId` dans `Services/StripeCheckout.swift`
et activer la capacité Apple Pay dans Xcode (Signing & Capabilities).

## 5. Lancer

Sélectionner un simulateur iPhone (ou un appareil), puis **⌘R**.

---

## Architecture

```
AgawaEat/
├── App/                 AgawaEatApp (@main, Firebase/Stripe init), AppDelegate (FCM), RootView
├── Navigation/          AppRouter (Route enum + NavigationStack), RootScreen
├── Theme/               KameatColors, Typography  (port de Color.kt / Type.kt)
├── Models/              Models.swift  (structs Codable + enums, mappés Firestore)
├── Utils/               Resource, Constants, LocationManager (CoreLocation), AppConfig
├── Services/            Repositories Firebase (Auth, Restaurant, Order, Cart, Payment),
│                        StorageUploader, StripeCheckout
├── ViewModels/          ObservableObject (Auth, Home, Cart, Order, Restaurant,
│                        Delivery, ClientOnboarding, Wallet)  — port des @HiltViewModel
├── Components/          KameatComponents (boutons, champs, cartes, badges…), ImagePicker
├── Views/
│   ├── Splash/          SplashView
│   ├── Onboarding/      OnboardingView, ProfileSelectionView
│   ├── Auth/            LoginView, RegisterView, ForgotPasswordView
│   ├── Client/          Home, RestaurantDetail, Cart/Checkout/Onboarding,
│   │                    Orders (tracking/historique/détail), Search/Favoris/Profil/
│   │                    Fidélité/Notifications/Adresses
│   ├── Restaurant/      Dashboard, Registration, Menu, AddItem/EditItem, Orders,
│   │                    Statistics, Live, Promos, Profile, Withdrawal
│   └── Delivery/        Dashboard, Registration, ActiveDelivery, Earnings, Profile
└── Resources/           Info.plist, Assets (couleurs, logo AgawaLogo), GoogleService-Info
```

### Correspondance Android → iOS

| Android (Kotlin/Compose) | iOS (SwiftUI) |
|--------------------------|---------------|
| Jetpack Compose | SwiftUI |
| Hilt `@HiltViewModel` | `ObservableObject` (singletons `*.shared` pour les repos) |
| Kotlin `Flow` / snapshot listeners | closures `ListenerRegistration` + `@Published` |
| `Resource<T>` sealed class | `enum Resource<T>` |
| Coil `AsyncImage` | `AsyncImage` natif (`RemoteImage`) |
| Google Maps Compose | MapKit / lien `maps.apple.com` |
| Stripe `rememberPaymentSheet` | `StripePaymentSheet.present(from:)` |
| Navigation Compose `NavHost` | `NavigationStack` + `AppRouter` |
| Firebase Android SDK | Firebase iOS SDK (même projet `kameat-food`) |

### Règles métier conservées (cf. mémoire projet)
- **Aucune donnée factice** : le contenu vient du scraping réel Google Places
  (Cloud Functions `importFromUrl`, filtre `isAfroRestaurant`). L'app n'affiche
  que ce qui existe en base.
- **Restaurants afro-descendants uniquement** : filtres de cuisine = africaines,
  antillaises, afro-latino, soul food.
- **0% de commission livreurs**, 10–15% restaurants.
- Onboarding client à la 1ère commande seulement (GPS → Google → SMS).

---

## Notes

- L'app force le **dark mode** (`UIUserInterfaceStyle = Dark`).
- Le `.xcodeproj` n'est **pas versionné** : on le régénère via `xcodegen generate`
  (voir `.gitignore`). Le vrai `GoogleService-Info.plist` non plus (secret).
- Sans `GoogleService-Info.plist` valide, `FirebaseApp.configure()` fait crasher
  l'app au lancement — c'est attendu, suivez l'étape 3.
- Alternative à XcodeGen : créer un projet Xcode « App » vide, glisser le dossier
  `AgawaEat/` dedans (Create groups), ajouter les 3 paquets SPM ci-dessus, et
  pointer l'Info.plist sur `AgawaEat/Resources/Info.plist`.
