import com.winlator.inputcontrols.PojavControlsImporter;
import org.json.JSONArray;
import org.json.JSONObject;

public final class PojavControlsImporterTest {
    private static void check(boolean ok, String message) { if (!ok) throw new AssertionError(message); }
    public static void main(String[] args) throws Exception {
        JSONObject layout = new JSONObject("{\"version\":4,\"mControlDataList\":[" +
            "{\"name\":\"W\",\"keycodes\":[87,0,0,0],\"width\":50,\"height\":50,\"dynamicX\":\"${margin} * 2 + ${width}\",\"dynamicY\":\"${bottom} - ${margin}\"}," +
            "{\"name\":\"Click\",\"keycodes\":[-3,0,0,0],\"dynamicX\":\"${right}\",\"dynamicY\":\"${margin}\"}," +
            "{\"name\":\"Keyboard\",\"keycodes\":[-1,0,0,0]}],\"mJoystickDataList\":[{\"name\":\"Stick\",\"dynamicX\":\"0\",\"dynamicY\":\"0\"}],\"mDrawerDataList\":[{}]}");
        PojavControlsImporter.Result result = PojavControlsImporter.convert(layout, 1000, 500, 1);
        JSONArray elements = result.profile.getJSONArray("elements");
        check(elements.length() == 3, "expected two buttons and one stick");
        check(result.skipped == 2 && result.approximated == 1, "skip/approximation counts");
        JSONObject w = elements.getJSONObject(0);
        check(w.getJSONArray("bindings").getString(0).equals("KEY_W"), "W mapping");
        check(Math.abs(w.getDouble("x") - .079) < .00001, "dynamic X expression");
        check(Math.abs(w.getDouble("y") - .946) < .00001, "dynamic Y expression");
        check(elements.getJSONObject(1).getJSONArray("bindings").getString(0).equals("MOUSE_LEFT_BUTTON"), "mouse mapping");
        check(elements.getJSONObject(2).getJSONArray("bindings").getString(1).equals("KEY_D"), "stick WASD");
        layout.getJSONArray("mControlDataList").getJSONObject(0).put("dynamicX", "dangerous(0)");
        check(PojavControlsImporter.convert(layout, 1000, 500, 1).approximated == 2, "unsupported expression fallback");
        layout.put("version", 2);
        try { PojavControlsImporter.convert(layout, 1000, 500, 1); throw new AssertionError("unsupported version accepted"); }
        catch (org.json.JSONException expected) {}
        layout.put("version", 8);
        JSONArray excess = new JSONArray(); for (int i = 0; i < 257; i++) excess.put(new JSONObject());
        layout.put("mControlDataList", excess);
        try { PojavControlsImporter.convert(layout, 1000, 500, 1); throw new AssertionError("oversized layout accepted"); }
        catch (org.json.JSONException expected) {}
        System.out.println("Pojav converter tests passed");
    }
}
