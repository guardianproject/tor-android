// Copyright 2005 Nick Mathewson, Roger Dingledine
// See LICENSE file for copying information
package net.freehaven.tor.control;

import java.io.IOException;
import java.io.Serial;

/**
 * An exception raised when Tor tells us about an error.
 */
public class TorControlError extends IOException {

    @Serial
    private static final long serialVersionUID = 3;

    private final int errorType;

    public TorControlError(int type, String s) {
        super(s);
        errorType = type;
    }

    public TorControlError(String s) {
        this(-1, s);
    }

    @SuppressWarnings("unused")
    public int getErrorType() {
        return errorType;
    }

    @SuppressWarnings("unused")
    public String getErrorMsg() {
        try {
            if (errorType == -1)
                return null;
            return TorControlCommands.ERROR_MSGS[errorType];
        } catch (ArrayIndexOutOfBoundsException ex) {
            return "Unrecognized error #"+errorType;
        }
    }
}

