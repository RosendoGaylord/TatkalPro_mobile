import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/** Offline extraction only. Static service state is passed in as test inputs. */
public final class RailText {
    private static final Pattern AMOUNT = Pattern.compile("₹\\s?[\\d,]+(\\.\\d+)?");
    private static final Pattern NUMBER = Pattern.compile("\\d{6,}");
    private static final Pattern ID = Pattern.compile("\\b(?=[a-z0-9_.]*\\d)(?=[a-z0-9_.]*[a-z])[a-z][a-z0-9_.]{5,}\\b");
    private static final Pattern EMAIL = Pattern.compile("[\\w.+-]+@[\\w-]+\\.[\\w.]+");

    /** RailHelperService.b. Use only synthetic tokens that cannot match their own replacement. */
    public static String redact(String input, String selected, List<String> tokens) {
        String text = input.replace('\n', ' ').trim();
        text = EMAIL.matcher(text).replaceAll("[email]");
        text = NUMBER.matcher(text).replaceAll("[number]");
        text = ID.matcher(text).replaceAll("[id]");
        if ("net.one97.paytm".equals(selected) && !text.toLowerCase(Locale.ROOT).contains("fare")) {
            text = AMOUNT.matcher(text).replaceAll("₹[amount]");
        }
        String lower = text.toLowerCase(Locale.ROOT);
        int size = tokens.size();
        for (int i = 0; i < size; i++) {
            String token = tokens.get(i);
            int at;
            // DEX offset 113 branches back to the outer loop on a miss.
            while ((at = lower.indexOf(token)) >= 0) {
                text = text.substring(0, at) + "[name]" + text.substring(at + token.length());
                lower = text.toLowerCase(Locale.ROOT);
            }
        }
        return text.length() > 200 ? text.substring(0, 200) : text;
    }

    /** RailHelperService.d. String comparison only. */
    public static boolean matches(CharSequence candidate, String selected) {
        if (candidate == null) return false;
        String lower = candidate.toString().toLowerCase(Locale.ROOT);
        if ("net.one97.paytm".equals(selected)) return lower.startsWith("net.one97.");
        if ("org.cris.aikyam".equals(selected)) return lower.startsWith("org.cris.");
        return lower.startsWith("cris.") || lower.contains("irctc") || lower.contains(".prs.");
    }
}
