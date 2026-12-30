package com.uibuild.example;

import android.app.Activity;
import android.os.Bundle;
import android.widget.Button;
import android.widget.TextView;

/**
 * Hand-written Activity (Scaffold Studio: user-owned, never overwritten by
 * generation). The XML layout defines the views; every state change goes
 * through Odin via {@link NativeBridge}, so the counter rules live in one
 * place shared with the desktop port.
 */
public class MainActivity extends Activity {
    private TextView countText;
    private Button resetButton;
    private int count = 0;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        countText = findViewById(R.id.countText);
        resetButton = findViewById(R.id.resetButton);

        findViewById(R.id.decButton).setOnClickListener(v -> apply(NativeBridge.ACTION_DEC));
        findViewById(R.id.incButton).setOnClickListener(v -> apply(NativeBridge.ACTION_INC));
        resetButton.setOnClickListener(v -> apply(NativeBridge.ACTION_RESET));

        refresh();
    }

    private void apply(int action) {
        count = NativeBridge.counterApply(action, count);
        refresh();
    }

    private void refresh() {
        countText.setText(Integer.toString(count));
        // Same rule as the Odin UI: Reset is disabled at zero.
        resetButton.setEnabled(count != 0);
    }
}
