import ghidra.app.script.GhidraScript;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.charset.StandardCharsets;

public class AnnotateGyrussGameplay extends GhidraScript {
    public void run() throws Exception {
        String[] args=getScriptArgs();
        int count=0;
        for(String line:Files.readAllLines(Path.of(args[0]),StandardCharsets.UTF_8)) {
            if(line.startsWith("#") || line.isBlank()) continue;
            String[] fields=line.split("\t",4);
            if(!fields[0].equals(args[1])) continue;
            long address=Long.parseLong(fields[1],16);
            createLabel(toAddr(address),fields[2],true);
            setPlateComment(toAddr(address),fields[3]);count++;
        }
        println("Applied "+count+" evidence-backed gameplay labels/comments for "+args[1]);
    }
}
