// lib/utils/faq_content.dart
// Help & FAQ content, bundled with the app so it works offline.
// To add a question: add a FaqItem to the same section in all four languages.
import 'package:flutter/material.dart';

class FaqItem {
  final String q;            // question
  final String a;            // short answer
  final List<String> steps;  // optional step-by-step guide
  const FaqItem(this.q, this.a, [this.steps = const []]);

  bool matches(String query) {
    final s = query.toLowerCase();
    return q.toLowerCase().contains(s) ||
        a.toLowerCase().contains(s) ||
        steps.any((x) => x.toLowerCase().contains(s));
  }
}

class FaqSection {
  final IconData icon;
  final String title;
  final List<FaqItem> items;
  const FaqSection(this.icon, this.title, this.items);
}

List<FaqSection> faqFor(String lang) => switch (lang) {
      'ti' => _ti,
      'am' => _am,
      'pt' => _pt,
      _ => _en,
    };

// ── English ───────────────────────────────────────────────
const _en = [
  FaqSection(Icons.rocket_launch_outlined, "Getting started", [
    FaqItem("How do I add a customer?",
        "Add each person who buys from you on credit once — then you can record their credits and payments.",
        ["Open the Customers tab at the bottom.",
         "Tap the \"Add Customer\" button.",
         "Type the name and phone number, or tap \"Import from Contacts\".",
         "Tap Save. The customer now appears in your list."]),
    FaqItem("How do I record a sale on credit?",
        "Open the customer and add a credit. Their balance goes up automatically.",
        ["Open the customer from the Customers tab.",
         "Tap Add Credit.",
         "Type the amount on the keypad. Bought several items? Tap + between amounts, e.g. 2000 + 1500 — the total is shown.",
         "Under \"Item, date or notes\" write what was bought (optional).",
         "Tap Save. A WhatsApp receipt opens if \"Auto-send WhatsApp Receipt\" is on."]),
    FaqItem("How do I record a payment from a customer?",
        "Open the customer and add a payment. Their balance goes down automatically.",
        ["Open the customer.",
         "Tap Payment.",
         "Type the amount the customer paid and tap Save."]),
    FaqItem("What does \"All Paid\" do?",
        "It records a payment for the customer's whole balance, so their balance becomes 0. Use it when a customer clears everything they owe."),
  ]),
  FaqSection(Icons.receipt_long_outlined, "Receipts & reminders", [
    FaqItem("How are WhatsApp receipts sent?",
        "After you save a credit or payment, WhatsApp opens with the receipt already written. You only need to press Send in WhatsApp.",
        ["Make sure the customer has a phone number.",
         "Keep \"Auto-send WhatsApp Receipt\" switched on when saving.",
         "WhatsApp opens — press the green Send button."]),
    FaqItem("What happens when I have no internet?",
        "You can keep working. Customers, credits and payments are saved on your phone and uploaded automatically when the internet comes back. Receipts that could not be sent are marked \"Not sent\".",
        ["When you are online again, open the customer.",
         "Tap \"Send all\" on the orange banner, or tap \"Not sent · Send\" on one record.",
         "Each item on the receipt shows the time it was really recorded."]),
    FaqItem("How do debt reminders work?",
        "Customers who still owe you after 30 days appear in a reminder banner on the home screen. Tap it to send them a polite reminder on WhatsApp.",
        ["Go to the Home tab and tap the reminder banner.",
         "Tap Send next to a customer.",
         "To stop reminders, go to Settings → Auto Debt Reminders."]),
    FaqItem("Can I share a PDF receipt?",
        "Yes. Open the customer, tap the ⋮ menu at the top right and choose \"Share PDF Receipt\". You can send it by WhatsApp, email or any other app."),
  ]),
  FaqSection(Icons.manage_accounts_outlined, "Account & settings", [
    FaqItem("How does the free trial work?",
        "New accounts can use everything for free during the trial. The badge at the top of the home screen shows how many days are left. When it ends, you can still see your records, but adding new ones is paused until your account is activated.",
        ["Contact the Hisab team (Settings → Help & Support → Contact support) to arrange payment.",
         "Once payment is confirmed we activate your account — the app updates by itself."]),
    FaqItem("How do I change my currency, language or WhatsApp number?",
        "Go to the Settings tab. Tap Edit on your profile to change your shop name or WhatsApp number. Currency and language have their own sections."),
    FaqItem("I forgot my password. What do I do?",
        "If you signed up with Google, just tap \"Log in with Google\" — no password needed. If you used email:",
        ["On the Log in screen tap \"Log in with email and password\".",
         "Tap \"Forgot password?\" and enter your email.",
         "Open the email we send (check Spam too) and choose a new password."]),
    FaqItem("I got a new phone. Will I lose my records?",
        "No. Your records are stored safely online with your account. Install Hisab on the new phone and log in the same way as before (Google or email) — everything comes back."),
  ]),
];

// ── ትግርኛ ────────────────────────────────────────────────
const _ti = [
  FaqSection(Icons.rocket_launch_outlined, "ምጅማር", [
    FaqItem("ዓሚል ብኸመይ ይውስኽ?",
        "ብልቓሕ ዝገዝእ ሰብ ሓንሳብ ወስኾ — ድሕሪኡ ዕዳኡን ክፍሊቱን ክትምዝግብ ትኽእል።",
        ["ኣብ ታሕቲ ዘሎ ገጽ ዓማዊል ክፈት።",
         "\"ዓሚል ወስኽ\" ጠውቕ።",
         "ስምን ቁጽሪ ስልክን ጸሓፍ፣ ወይ \"ካብ ኮንታክት ኣምጽእ\" ጠውቕ።",
         "ዓቅብ ጠውቕ። ዓሚል ኣብ ዝርዝርካ ይርአ።"]),
    FaqItem("ብልቓሕ ዝተሸጠ ብኸመይ ይምዝገብ?",
        "ነቲ ዓሚል ክፈትን ዕዳ ወስኽን። ዕዳኡ ባዕሉ ይውስኽ።",
        ["ካብ ገጽ ዓማዊል ነቲ ዓሚል ክፈት።",
         "ዕዳ ወስኽ ጠውቕ።",
         "መጠን ኣእቱ። ብዙሕ ኣቑሑት ድዩ? ኣብ መንጎ መጠናት + ጠውቕ፣ ንኣብነት 2000 + 1500 — ድምሩ ይርአ።",
         "ኣብ \"ዓይነት፣ ዕለት ወይ ሓበሬታ\" እንታይ ከም ዝተገዝአ ጸሓፍ (ኣማራጺ)።",
         "ዓቅብ ጠውቕ። \"ናብ ዋትስኣፕ ስደዶ\" ተወሊዑ እንተሎ ሪሲት ይኽፈት።"]),
    FaqItem("ክፍሊት ካብ ዓሚል ብኸመይ ይምዝገብ?",
        "ነቲ ዓሚል ክፈትን ክፍሊት ወስኽን። ዕዳኡ ባዕሉ ይጐድል።",
        ["ነቲ ዓሚል ክፈት።",
         "ክፍሊት ጠውቕ።",
         "ዓሚል ዝኸፈሎ መጠን ኣእቲኻ ዓቅብ ጠውቕ።"]),
    FaqItem("\"ዕዳ ወዲኡ\" እንታይ ይገብር?",
        "ንምሉእ ዕዳ ዓሚል ከም ክፍሊት ይምዝግብ፣ ዕዳኡ 0 ይኸውን። ዓሚል ኩሉ ዕዳኡ ምስ ከፈለ ተጠቐመሉ።"),
  ]),
  FaqSection(Icons.receipt_long_outlined, "ሪሲትን መዘኻኸርን", [
    FaqItem("ሪሲት ዋትስኣፕ ብኸመይ ይስደድ?",
        "ዕዳ ወይ ክፍሊት ምስ ዓቀብካ ዋትስኣፕ ምስ ዝተጻሕፈ ሪሲት ይኽፈት። ኣብ ዋትስኣፕ ስደድ ጥራይ ጠውቕ።",
        ["ዓሚል ቁጽሪ ስልኪ ከም ዘለዎ ኣረጋግጽ።",
         "ክትዓቅብ ከለኻ \"ናብ ዋትስኣፕ ስደዶ\" ተወሊዑ ይጽናሕ።",
         "ዋትስኣፕ ምስ ተኸፍተ ነቲ ቀጠልያ ስደድ ጠውቕ።"]),
    FaqItem("ኢንተርነት እንተዘይብለይ እንታይ ይኸውን?",
        "ስራሕካ ክትቅጽል ትኽእል። ዓማዊል፣ ዕዳን ክፍሊትን ኣብ ስልክኻ ይዕቀቡ፣ ኢንተርነት ምስ ተመለሰ ባዕሎም ይሰቕሉ። ዘይተሰደዱ ሪሲትታት \"ኣይተሰደደን\" ተባሂሎም ይምልከቱ።",
        ["ኢንተርነት ምስ ረኸብካ ነቲ ዓሚል ክፈት።",
         "ኣብቲ ብርቱኳናዊ መልእኽቲ \"ኩሉ ስደድ\" ጠውቕ፣ ወይ ኣብ ሓደ መዝገብ \"ኣይተሰደደን · ስደድ\" ጠውቕ።",
         "ኣብ ሪሲት ነፍሲ ወከፍ መዝገብ ብሓቂ ዝተመዝገበሉ ሰዓት የርኢ።"]),
    FaqItem("መዘኻኸሪ ዕዳ ብኸመይ ይሰርሕ?",
        "ድሕሪ 30 መዓልቲ ገና ዕዳ ዘለዎም ዓማዊል ኣብ ቀንዲ ገጽ ይርኣዩ። ጠዊቕካ ብዋትስኣፕ ብትሕትና ኣዘኻኽሮም።",
        ["ናብ ቀንዲ ገጽ ኬድካ ነቲ መዘኻኸሪ ጠውቕ።",
         "ጥቓ ዓሚል ስደድ ጠውቕ።",
         "መዘኻኸሪ ንምጥፋእ ናብ ቅንብር → ሰሌዳ ዕዳ ዘዝክር ኪድ።"]),
    FaqItem("ሪሲት PDF ክልእኽ ይኽእል ድየ?",
        "እወ። ነቲ ዓሚል ክፈት፣ ኣብ ላዕሊ የማን ⋮ ጠውቕ፣ \"ሪሲት PDF ኣካፍል\" ምረጽ። ብዋትስኣፕ፣ ኢመይል ወይ ካልእ ክትሰዶ ትኽእል።"),
  ]),
  FaqSection(Icons.manage_accounts_outlined, "ኣካውንትን ቅንብርን", [
    FaqItem("ነጻ ፈተነ ብኸመይ ይሰርሕ?",
        "ሓደሽቲ ኣካውንትታት ኣብ እዋን ፈተነ ኩሉ ብነጻ ይጥቀሙ። ኣብ ላዕሊ ቀንዲ ገጽ ዘሎ ምልክት ክንደይ መዓልቲ ከም ዝተረፈ የርኢ። ምስ ተወድአ መዝገብካ ክትርኢ ትኽእል፣ ሓድሽ ምውሳኽ ግን ኣካውንትካ ክሳብ ዝንቀሳቐስ ይዕጾ።",
        ["ክፍሊት ንምስምማዕ ንጉጅለ Hisab ተወከስ (ቅንብር → ሓገዝን ደገፍን → ደገፍ ተወከስ)።",
         "ክፍሊት ምስ ተረጋገጸ ኣካውንትካ ነንቀሳቕሶ — ኣፕ ባዕሉ ይሓድስ።"]),
    FaqItem("ባጤራ፣ ቋንቋ ወይ ቁጽሪ ዋትስኣፕ ብኸመይ ይቕየር?",
        "ናብ ገጽ ቅንብር ኪድ። ስም ድኳን ወይ ቁጽሪ ዋትስኣፕ ንምቕያር ኣብ ፕሮፋይልካ ኣርም ጠውቕ። ባጤራን ቋንቋን ናይ ገዛእ ርእሶም ክፍሊ ኣለዎም።"),
    FaqItem("ፓስዎርድ ረሲዐ። እንታይ ይግበር?",
        "ብጉግል እንተተመዝጊብካ \"ብጉግል እቶ\" ጥራይ ጠውቕ — ፓስዎርድ ኣየድልን። ብኢመይል እንተተመዝጊብካ፦",
        ["ኣብ ገጽ እቶ \"ብኢመይልን ፓስዎርድን እቶ\" ጠውቕ።",
         "\"ፓስዎርድ ረሲዕካ?\" ጠዊቕካ ኢመይልካ ኣእቱ።",
         "ዝሰደድናልካ ኢመይል ክፈት (ኣብ Spam እውን ርአ) ሓድሽ ፓስዎርድ ምረጽ።"]),
    FaqItem("ሓድሽ ስልኪ ገዚአ። መዝገበይ ክጠፍእ ድዩ?",
        "ኣይፋል። መዝገብካ ምስ ኣካውንትካ ብውሑስ ኦንላይን ይዕቀብ። ኣብቲ ሓድሽ ስልኪ Hisab ኣውሪድካ ብዝኣተኻሉ መገዲ (ጉግል ወይ ኢመይል) እቶ — ኩሉ ይምለስ።"),
  ]),
];

// ── አማርኛ ────────────────────────────────────────────────
const _am = [
  FaqSection(Icons.rocket_launch_outlined, "መጀመሪያ", [
    FaqItem("ደንበኛ እንዴት እጨምራለሁ?",
        "በብድር የሚገዛዎትን ሰው አንዴ ይጨምሩ — ከዚያ ብድሩንና ክፍያውን መመዝገብ ይችላሉ።",
        ["ከታች ያለውን የደንበኞች ገጽ ይክፈቱ።",
         "\"ደንበኛ ጨምር\" የሚለውን ቁልፍ ይጫኑ።",
         "ስምና ስልክ ቁጥር ይጻፉ፣ ወይም \"ከእውቂያዎች አስመጣ\" ይጫኑ።",
         "አስቀምጥ ይጫኑ። ደንበኛው በዝርዝርዎ ይታያል።"]),
    FaqItem("በብድር የተሸጠን እንዴት እመዘግባለሁ?",
        "ደንበኛውን ከፍተው ብድር ይጨምሩ። ዕዳው በራሱ ይጨምራል።",
        ["ከደንበኞች ገጽ ደንበኛውን ይክፈቱ።",
         "ብድር ጨምር ይጫኑ።",
         "መጠኑን ያስገቡ። ብዙ ዕቃ ነው? በመጠኖች መካከል + ይጫኑ፣ ለምሳሌ 2000 + 1500 — ድምሩ ይታያል።",
         "በ\"ዓይነት፣ ቀን ወይም ማስታወሻ\" የተገዛውን ይጻፉ (አማራጭ)።",
         "አስቀምጥ ይጫኑ። \"WhatsApp ደረሰኝ ላክ\" ከበራ ደረሰኝ ይከፈታል።"]),
    FaqItem("ከደንበኛ ክፍያ እንዴት እመዘግባለሁ?",
        "ደንበኛውን ከፍተው ክፍያ ይጨምሩ። ዕዳው በራሱ ይቀንሳል።",
        ["ደንበኛውን ይክፈቱ።",
         "ክፍያ ይጫኑ።",
         "ደንበኛው የከፈለውን መጠን አስገብተው አስቀምጥ ይጫኑ።"]),
    FaqItem("\"ሙሉ ክፍያ\" ምን ያደርጋል?",
        "የደንበኛውን ሙሉ ዕዳ እንደ ክፍያ ይመዘግባል፣ ዕዳው 0 ይሆናል። ደንበኛው ሁሉንም ሲከፍል ይጠቀሙበት።"),
  ]),
  FaqSection(Icons.receipt_long_outlined, "ደረሰኞችና ማስታወሻዎች", [
    FaqItem("የWhatsApp ደረሰኝ እንዴት ይላካል?",
        "ብድር ወይም ክፍያ ካስቀመጡ በኋላ WhatsApp ደረሰኙ ተጽፎ ይከፈታል። በWhatsApp ላክ የሚለውን ብቻ ይጫኑ።",
        ["ደንበኛው ስልክ ቁጥር እንዳለው ያረጋግጡ።",
         "ሲያስቀምጡ \"WhatsApp ደረሰኝ ላክ\" እንደበራ ይተዉት።",
         "WhatsApp ሲከፈት አረንጓዴውን ላክ ቁልፍ ይጫኑ።"]),
    FaqItem("ኢንተርኔት ከሌለኝ ምን ይሆናል?",
        "መስራት መቀጠል ይችላሉ። ደንበኞች፣ ብድርና ክፍያዎች በስልክዎ ይቀመጣሉ፤ ኢንተርኔት ሲመለስ በራሳቸው ይጫናሉ። ያልተላኩ ደረሰኞች \"አልተላከም\" ተብለው ይታያሉ።",
        ["ኢንተርኔት ሲመለስ ደንበኛውን ይክፈቱ።",
         "በብርቱካናማው መልዕክት \"ሁሉንም ላክ\" ይጫኑ፣ ወይም በአንድ መዝገብ ላይ \"አልተላከም · ላክ\" ይጫኑ።",
         "በደረሰኙ እያንዳንዱ መዝገብ በትክክል የተመዘገበበትን ሰዓት ያሳያል።"]),
    FaqItem("የዕዳ ማስታወሻ እንዴት ይሰራል?",
        "ከ30 ቀን በኋላ አሁንም ዕዳ ያለባቸው ደንበኞች በዋናው ገጽ ይታያሉ። ተጭነው በWhatsApp በትህትና ያስታውሷቸው።",
        ["ወደ ዋናው ገጽ ሄደው ማስታወሻውን ይጫኑ።",
         "ከደንበኛው አጠገብ ላክ ይጫኑ።",
         "ማስታወሻ ለማጥፋት ወደ ቅንብሮች → ራስ ሰር የዕዳ ማሳሰቢያ ይሂዱ።"]),
    FaqItem("PDF ደረሰኝ ማጋራት እችላለሁ?",
        "አዎ። ደንበኛውን ይክፈቱ፣ ከላይ በቀኝ ⋮ ይጫኑና \"PDF ደረሰኝ አጋራ\" ይምረጡ። በWhatsApp፣ በኢሜይል ወይም በሌላ መተግበሪያ መላክ ይችላሉ።"),
  ]),
  FaqSection(Icons.manage_accounts_outlined, "መለያና ቅንብሮች", [
    FaqItem("ነጻ ሙከራው እንዴት ይሰራል?",
        "አዲስ መለያዎች በሙከራ ጊዜ ሁሉንም በነጻ ይጠቀማሉ። በዋናው ገጽ ላይ ያለው ምልክት ስንት ቀን እንደቀረ ያሳያል። ሲያልቅ መዝገቦችዎን ማየት ይችላሉ፤ አዲስ መጨመር ግን መለያዎ እስኪነቃ ይቆማል።",
        ["ክፍያ ለማመቻቸት የHisab ቡድንን ያግኙ (ቅንብሮች → እገዛና ድጋፍ → ድጋፍ ያግኙ)።",
         "ክፍያው ሲረጋገጥ መለያዎን እናነቃለን — መተግበሪያው በራሱ ይታደሳል።"]),
    FaqItem("ገንዘብ፣ ቋንቋ ወይም የWhatsApp ቁጥር እንዴት እቀይራለሁ?",
        "ወደ ቅንብሮች ገጽ ይሂዱ። የሱቅ ስም ወይም የWhatsApp ቁጥር ለመቀየር በመገለጫዎ ላይ አስተካክል ይጫኑ። ገንዘብና ቋንቋ የራሳቸው ክፍል አላቸው።"),
    FaqItem("የይለፍ ቃሌን ረሳሁ። ምን ላድርግ?",
        "በGoogle ከተመዘገቡ \"በGoogle ይግቡ\" ብቻ ይጫኑ — የይለፍ ቃል አያስፈልግም። በኢሜይል ከተመዘገቡ፦",
        ["በመግቢያ ገጹ \"በኢሜይልና በይለፍ ቃል ይግቡ\" ይጫኑ።",
         "\"የይለፍ ቃል ረሱ?\" ተጭነው ኢሜይልዎን ያስገቡ።",
         "የላክንልዎትን ኢሜይል ይክፈቱ (Spam ውስጥም ይመልከቱ) እና አዲስ የይለፍ ቃል ይምረጡ።"]),
    FaqItem("አዲስ ስልክ ገዛሁ። መዝገቦቼ ይጠፋሉ?",
        "አይጠፉም። መዝገቦችዎ ከመለያዎ ጋር በደህና በመስመር ላይ ይቀመጣሉ። በአዲሱ ስልክ Hisab ጭነው እንደበፊቱ (Google ወይም ኢሜይል) ይግቡ — ሁሉም ይመለሳል።"),
  ]),
];

// ── Português ─────────────────────────────────────────────
const _pt = [
  FaqSection(Icons.rocket_launch_outlined, "Primeiros passos", [
    FaqItem("Como adiciono um cliente?",
        "Adicione uma vez cada pessoa que compra a crédito — depois pode registar os seus créditos e pagamentos.",
        ["Abra o separador Clientes em baixo.",
         "Toque no botão \"Adicionar Cliente\".",
         "Escreva o nome e o telefone, ou toque em \"Importar dos Contactos\".",
         "Toque em Guardar. O cliente aparece na sua lista."]),
    FaqItem("Como registo uma venda a crédito?",
        "Abra o cliente e adicione um crédito. O saldo dele aumenta automaticamente.",
        ["Abra o cliente no separador Clientes.",
         "Toque em Adicionar Crédito.",
         "Escreva o valor no teclado. Vários artigos? Toque em + entre os valores, ex. 2000 + 1500 — o total aparece.",
         "Em \"Item, data ou notas\" escreva o que foi comprado (opcional).",
         "Toque em Guardar. O recibo de WhatsApp abre se \"Enviar Recibo por WhatsApp\" estiver ligado."]),
    FaqItem("Como registo um pagamento de um cliente?",
        "Abra o cliente e adicione um pagamento. O saldo dele diminui automaticamente.",
        ["Abra o cliente.",
         "Toque em Pagamento.",
         "Escreva o valor pago e toque em Guardar."]),
    FaqItem("O que faz \"Tudo Pago\"?",
        "Regista um pagamento do saldo total do cliente, que passa a 0. Use quando o cliente pagar tudo o que deve."),
  ]),
  FaqSection(Icons.receipt_long_outlined, "Recibos e lembretes", [
    FaqItem("Como são enviados os recibos de WhatsApp?",
        "Depois de guardar um crédito ou pagamento, o WhatsApp abre com o recibo já escrito. Só precisa de tocar em Enviar no WhatsApp.",
        ["Confirme que o cliente tem número de telefone.",
         "Deixe ligado \"Enviar Recibo por WhatsApp\" ao guardar.",
         "Quando o WhatsApp abrir, toque no botão verde Enviar."]),
    FaqItem("O que acontece quando não tenho internet?",
        "Pode continuar a trabalhar. Clientes, créditos e pagamentos ficam guardados no telefone e são enviados automaticamente quando a internet voltar. Os recibos não enviados ficam marcados \"Não enviado\".",
        ["Quando estiver online, abra o cliente.",
         "Toque em \"Enviar todos\" no aviso laranja, ou em \"Não enviado · Enviar\" num registo.",
         "Cada item do recibo mostra a hora em que foi realmente registado."]),
    FaqItem("Como funcionam os lembretes de dívida?",
        "Clientes que ainda devem após 30 dias aparecem num aviso no ecrã inicial. Toque nele para lhes enviar um lembrete educado pelo WhatsApp.",
        ["Vá ao separador Início e toque no aviso de lembretes.",
         "Toque em Enviar ao lado do cliente.",
         "Para desligar, vá a Definições → Lembretes Automáticos de Dívida."]),
    FaqItem("Posso partilhar um recibo em PDF?",
        "Sim. Abra o cliente, toque no menu ⋮ no canto superior direito e escolha \"Partilhar Recibo PDF\". Pode enviá-lo por WhatsApp, email ou outra aplicação."),
  ]),
  FaqSection(Icons.manage_accounts_outlined, "Conta e definições", [
    FaqItem("Como funciona o teste grátis?",
        "Contas novas podem usar tudo de graça durante o teste. O selo no topo do ecrã inicial mostra quantos dias faltam. Quando terminar, ainda vê os seus registos, mas adicionar novos fica suspenso até a conta ser ativada.",
        ["Contacte a equipa Hisab (Definições → Ajuda e Suporte → Contactar suporte) para combinar o pagamento.",
         "Depois de confirmado o pagamento, ativamos a sua conta — a aplicação atualiza sozinha."]),
    FaqItem("Como mudo a moeda, o idioma ou o número de WhatsApp?",
        "Vá ao separador Definições. Toque em Editar no seu perfil para mudar o nome da loja ou o número de WhatsApp. A moeda e o idioma têm secções próprias."),
    FaqItem("Esqueci-me da palavra-passe. O que faço?",
        "Se se registou com Google, basta tocar em \"Entrar com Google\" — não precisa de palavra-passe. Se usou email:",
        ["No ecrã Entrar, toque em \"Entrar com email e palavra-passe\".",
         "Toque em \"Esqueceu a palavra-passe?\" e escreva o seu email.",
         "Abra o email que enviamos (veja também o Spam) e escolha uma nova palavra-passe."]),
    FaqItem("Tenho um telefone novo. Vou perder os registos?",
        "Não. Os seus registos ficam guardados em segurança online, na sua conta. Instale o Hisab no telefone novo e entre da mesma forma (Google ou email) — tudo volta."),
  ]),
];
