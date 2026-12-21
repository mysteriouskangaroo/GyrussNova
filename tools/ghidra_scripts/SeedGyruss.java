// Canonical Konami Gyruss main Z80 view. Hardware: pinned MAME gyruss.cpp.
import ghidra.app.script.GhidraScript;
import ghidra.program.model.data.WordDataType;

public class SeedGyruss extends GhidraScript {
    public void run() throws Exception {
        currentProgram.getMemory().getBlock(toAddr(0)).setName("MAIN_Z80_ROM");
        currentProgram.getMemory().getBlock(toAddr(0)).setWrite(false);
        currentProgram.getMemory().getBlock(toAddr(0)).setExecute(true);
        long[] starts = {0x8000,0x8400,0x9000,0xa000,0xc000};
        long[] sizes = {0x400,0x400,0x1000,0x800,0x188};
        String[] blocks = {"COLOR_RAM","VIDEO_RAM","WORK_RAM","SHARED_WITH_KONAMI1","IO"};
        for(int i=0;i<starts.length;i++)
            currentProgram.getMemory().createUninitializedBlock(blocks[i],toAddr(starts[i]),sizes[i],false).setWrite(true);
        long[] io = {0x8000,0x8400,0x9000,0xa000,0xa200,0xa700,0xa701,0xa702,0xc000,0xc080,0xc0a0,0xc0c0,0xc0e0,0xc100,0xc180,0xc185};
        String[] names = {"COLOR_RAM_BASE","VIDEO_RAM_BASE","WORK_RAM_BASE","SHARED_SPRITES_ODD","SHARED_SPRITES_EVEN","SHARED_FRAME_PARITY","SPRITE_DRAW_SEMAPHORE","SPRITE_QUEUE_SEMAPHORE","DSW2_READ_WATCHDOG_WRITE","SYSTEM_READ_SOUND_IRQ_WRITE","PLAYER1_INPUT","PLAYER2_INPUT","COINAGE_DIP_READ","DSW3_READ_SOUND_COMMAND_WRITE","MAIN_NMI_ENABLE","FLIP_SCREEN_LATCH"};
        for(int i=0;i<io.length;i++) createLabel(toAddr(io[i]),names[i],true);
        for(long entry : new long[]{0,0x38,0x66}) { addEntryPoint(toAddr(entry)); disassemble(toAddr(entry)); }
        createLabel(toAddr(0),"RESET",true);
        createLabel(toAddr(0x66),"VBLANK_NMI",true);
        createLabel(toAddr(0x30),"INLINE_WORD_TABLE_DISPATCH",true);
        disassemble(toAddr(0x30));
        createFunction(toAddr(0x30),"INLINE_WORD_TABLE_DISPATCH").setNoReturn(true);
        // 0184 masks the mode to 0..3; RST30 consumes four inline pointers.
        // The NMI explicitly pushes continuation0192 before this dispatch.
        for(int offset=0;offset<8;offset+=2) {
            clearListing(toAddr(0x18a+offset),toAddr(0x18b+offset));
            createData(toAddr(0x18a+offset),new WordDataType());
            int target=currentProgram.getMemory().getShort(toAddr(0x18a+offset))&0xffff;
            addEntryPoint(toAddr(target));disassemble(toAddr(target));
        }
        // RST30 consumes inline state tables; auto-analysis cannot follow
        // these computed jumps without the concrete table entries.
        // 4B68 dispatches six planet renderers through4B70. Mars4CCA has a
        // life-counter sum dependency that must be analyzed beyond boot tests.
        int[][] tables={{0x0f02,2},{0x0f2c,10},{0x1026,14},{0x0830,24},{0x2541,13},{0x4649,3},{0x3181,6},{0x0620,9},{0x4b70,6}};
        for(int[] table:tables) for(int index=0;index<table[1];index++) {
            long address=table[0]+index*2;
            clearListing(toAddr(address),toAddr(address+1));
            createData(toAddr(address),new WordDataType());
            int target=currentProgram.getMemory().getShort(toAddr(address))&0xffff;
            if(target>=0x6000) throw new Exception("State target outside populated ROM");
            addEntryPoint(toAddr(target));disassemble(toAddr(target));
        }
        setPlateComment(toAddr(0),"Original Konami Gyruss (1983). Physical source-built main Z80 chips. Initial reconstruction; preserve startup behavior and trace native integrity checks before modifying code.");
        setPlateComment(toAddr(0xa000),"Shared physical RAM: main Z80 A000-A7FF aliases Konami-1 6000-67FF. Driver header describes double-buffered sprite queues and A700-A702 handshakes; establish exact record semantics from ROM callers before changing them.");
        setPlateComment(toAddr(0xc0a0),"Main player input: active-low left/right/up/down bits 0..3, fire bit4. Trace input consumption into player/projectile state; this address is not a projectile state byte.");
    }
}
