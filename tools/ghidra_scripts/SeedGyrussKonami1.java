// Instruction-aware opcode-only Konami-1 decoding. Never export this as a ROM.
import ghidra.app.script.GhidraScript;
import ghidra.app.cmd.disassemble.DisassembleCommand;
import ghidra.app.util.PseudoDisassembler;
import ghidra.app.util.PseudoInstruction;
import ghidra.program.model.address.Address;
import ghidra.program.model.address.AddressSet;
import ghidra.program.model.mem.Memory;
import java.util.*;
import java.io.PrintWriter;
import java.nio.charset.StandardCharsets;

public class SeedGyrussKonami1 extends GhidraScript {
    private int decode(int value, int pc) {
        int[] masks = {0x22,0x82,0x28,0x88};
        return value ^ masks[((pc & 8) >> 2) | ((pc & 2) >> 1)];
    }
    public void run() throws Exception {
        Memory memory = currentProgram.getMemory();
        byte[] raw = new byte[0x2000];
        memory.getBytes(toAddr(0xe000),raw);
        memory.getBlock(toAddr(0xe000)).setName("KONAMI1_ANALYSIS_OPCODES");
        memory.getBlock(toAddr(0xe000)).setWrite(false);
        memory.getBlock(toAddr(0xe000)).setExecute(true);
        memory.createUninitializedBlock("SCANLINE_READ",toAddr(0),1,false);
        memory.createUninitializedBlock("IRQ_ENABLE_WRITE",toAddr(0x2000),1,false).setWrite(true);
        memory.createUninitializedBlock("LOCAL_AND_SPRITE_RAM",toAddr(0x4000),0x800,false).setWrite(true);
        memory.createUninitializedBlock("SHARED_WITH_MAIN_Z80",toAddr(0x6000),0x800,false).setWrite(true);
        long[] io={0,0x2000,0x4040,0x6000,0x6700,0x6701,0x6702};
        String[] names={"SCANLINE_READ","SUB_IRQ_ENABLE","SPRITE_RAM_BASE","SHARED_MAIN_A000","SHARED_FRAME_PARITY","SPRITE_DRAW_SEMAPHORE","SPRITE_QUEUE_SEMAPHORE"};
        for(int i=0;i<io.length;i++) createLabel(toAddr(io[i]),names[i],true);
        ArrayDeque<Integer> pending = new ArrayDeque<>();
        for(int vector=0xfff2;vector<=0xfffe;vector+=2) {
            int offset=vector-0xe000;
            int target=((raw[offset]&255)<<8)|(raw[offset+1]&255);
            pending.add(target);
            addEntryPoint(toAddr(target));
            createLabel(toAddr(vector),"VECTOR_"+Integer.toHexString(vector).toUpperCase(),true);
        }
        int[] owner=new int[0x2000]; Arrays.fill(owner,-1);
        TreeMap<Integer,Integer> instructions=new TreeMap<>();
        TreeMap<Integer,Integer> patches=new TreeMap<>();
        ArrayList<String> unresolved=new ArrayList<>();
        PseudoDisassembler decoder=new PseudoDisassembler(currentProgram);
        while(!pending.isEmpty() && !monitor.isCancelled()) {
            int pc=pending.removeFirst();
            if(pc<0xe000 || pc>=0xfff0 || instructions.containsKey(pc)) continue;
            if(owner[pc-0xe000]!=-1) { unresolved.add(String.format("Overlapping entry %04X",pc)); continue; }
            int first=decode(raw[pc-0xe000]&255,pc);
            memory.setByte(toAddr(pc),(byte)first);
            boolean prefix=first==0x10 || first==0x11;
            if(prefix) memory.setByte(toAddr(pc+1),(byte)decode(raw[pc+1-0xe000]&255,pc+1));
            PseudoInstruction ins;
            try { ins=decoder.disassemble(toAddr(pc)); }
            catch(Exception e) { ins=null; }
            if(ins==null) {
                memory.setByte(toAddr(pc),raw[pc-0xe000]);
                if(prefix) memory.setByte(toAddr(pc+1),raw[pc+1-0xe000]);
                unresolved.add(String.format("Undecoded instruction %04X",pc)); continue;
            }
            int length=ins.getLength();
            boolean overlap=pc+length>0xfff0;
            for(int i=0;i<length && !overlap;i++) overlap=owner[pc+i-0xe000]!=-1;
            if(overlap) {
                memory.setByte(toAddr(pc),raw[pc-0xe000]);
                if(prefix) memory.setByte(toAddr(pc+1),raw[pc+1-0xe000]);
                unresolved.add(String.format("Overlapping instruction %04X",pc)); continue;
            }
            for(int i=0;i<length;i++) owner[pc+i-0xe000]=pc;
            instructions.put(pc,length); patches.put(pc,first);
            if(prefix) patches.put(pc+1,decode(raw[pc+1-0xe000]&255,pc+1));
            for(Address flow:ins.getFlows()) pending.add((int)flow.getOffset());
            // Extended JSR/JMP are described as computed by Ghidra's language.
            // Their raw absolute operands still give us the concrete target.
            if(first==0xbd || first==0x7e)
                pending.add(((raw[pc+1-0xe000]&255)<<8)|(raw[pc+2-0xe000]&255));
            if(first==0x8d) pending.add((pc+2+raw[pc+1-0xe000])&0xffff);
            if(first==0x17) {
                int relative=(short)(((raw[pc+1-0xe000]&255)<<8)|(raw[pc+2-0xe000]&255));
                pending.add((pc+3+relative)&0xffff);
            }
            if(ins.getFallThrough()!=null) pending.add((int)ins.getFallThrough().getOffset());
            if(ins.getFlowType().isComputed() && first!=0xbd && first!=0x7e)
                unresolved.add(String.format("Computed flow %04X: %s",pc,ins));
        }
        for(Map.Entry<Integer,Integer> entry:instructions.entrySet()) {
            Address start=toAddr(entry.getKey());
            DisassembleCommand command=new DisassembleCommand(start,new AddressSet(start,start.add(entry.getValue()-1)),false);
            if(!command.applyTo(currentProgram)) throw new Exception("Could not create instruction at "+start);
        }
        setPlateComment(toAddr(0xe000),"ANALYSIS COPY ONLY. Konami-1 XOR is applied only to discovered opcode fetch bytes (including 10/11 prefixes); operands, vectors and data retain physical values. Worklist begins at native vectors, follows direct flows and fallthrough, and records computed flows for later manual analysis. Never burn or package this view. Source-built physical bytes are cpu-sub-physical.bin / gyrussk.9.");
        String[] args=getScriptArgs();
        try(PrintWriter out=new PrintWriter(args[0],StandardCharsets.UTF_8)) {
            out.println("Konami-1 opcode-only analysis; not a physical ROM image.");
            out.println("Instructions: "+instructions.size());
            for(Map.Entry<Integer,Integer> patch:patches.entrySet())
                out.printf("OPCODE %04X physical=%02X decoded=%02X%n",patch.getKey(),raw[patch.getKey()-0xe000]&255,patch.getValue());
            for(String item:unresolved) out.println("UNRESOLVED "+item);
        }
        println("Decoded "+instructions.size()+" reachable Konami-1 instructions; "+unresolved.size()+" unresolved flow notes.");
    }
}
