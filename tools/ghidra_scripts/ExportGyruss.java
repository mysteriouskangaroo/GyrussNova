import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Instruction;
import ghidra.program.model.listing.InstructionIterator;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;

public class ExportGyruss extends GhidraScript {
    public void run() throws Exception {
        String[] args=getScriptArgs();
        try(PrintWriter out=new PrintWriter(args[0],StandardCharsets.UTF_8)) {
            out.println("Gyruss static analysis: "+currentProgram.getName());
            out.println("Analysis listing, not assembler input or physical chip bytes.");
            InstructionIterator iterator=currentProgram.getListing().getInstructions(true);
            int count=0;
            while(iterator.hasNext()) {
                Instruction ins=iterator.next();
                StringBuilder hex=new StringBuilder();
                for(byte value:ins.getBytes()) hex.append(String.format("%02X",value&255));
                out.printf("%s  %-12s %s%n",ins.getAddress(),hex,ins);
                count++;
            }
            out.println("Instructions: "+count);
        }
    }
}
