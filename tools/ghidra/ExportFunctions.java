// Exports Ghidra function entries for the x86recomp CSV reader.
// CSV columns: virtual address (hex), body size (bytes), is thunk (boolean).
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Function;
import ghidra.program.model.listing.FunctionIterator;
import java.io.BufferedWriter;
import java.io.File;
import java.io.FileWriter;
import java.io.IOException;

public class ExportFunctions extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        if (args.length < 1) {
            printerr("Usage: ExportFunctions.java <output.csv>");
            throw new IllegalArgumentException("Missing output CSV path");
        }

        File output = new File(args[0]);
        File parent = output.getAbsoluteFile().getParentFile();
        if (parent != null && !parent.exists() && !parent.mkdirs()) {
            throw new IOException("Cannot create output directory: " + parent);
        }

        FunctionIterator functions = currentProgram.getFunctionManager().getFunctions(true);
        long count = 0;
        try (BufferedWriter writer = new BufferedWriter(new FileWriter(output))) {
            writer.write("address,size,is_thunk");
            writer.newLine();
            while (functions.hasNext() && !monitor.isCancelled()) {
                Function function = functions.next();
                long address = function.getEntryPoint().getOffset();
                long size = function.getBody().getNumAddresses();
                writer.write(String.format("%08x,%d,%s", address, size, Boolean.toString(function.isThunk())));
                writer.newLine();
                count++;
            }
        }

        if (monitor.isCancelled()) {
            throw new IOException("Ghidra analysis cancelled before function export completed");
        }
        println("Exported " + count + " functions to " + output.getAbsolutePath());
    }
}
