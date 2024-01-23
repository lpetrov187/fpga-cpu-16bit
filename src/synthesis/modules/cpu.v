module cpu #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
) (
    input clk,
    input rst_n,
    input [DATA_WIDTH - 1 : 0] mem_in,
    input [DATA_WIDTH - 1 : 0] in,
    output reg mem_we,
    output reg [ADDR_WIDTH - 1 : 0] mem_addr,
    output reg [DATA_WIDTH - 1 : 0] mem_data,
    output [DATA_WIDTH - 1 : 0] out,
    output [ADDR_WIDTH - 1 : 0] pc,
    output [ADDR_WIDTH - 1 : 0] sp
);

    reg sp_ld;
    reg [ADDR_WIDTH - 1 : 0] sp_in;

    register #(ADDR_WIDTH) sp_reg(
        .clk(clk),
        .rst_n(rst_n),
        .cl(1'b0),
        .ld(sp_ld),
        .in(sp_in),
        .inc(1'b0),
        .dec(1'b0),
        .sr(1'b0),
        .ir(1'b0),
        .sl(1'b0),
        .il(1'b0),
        .out(sp)
    ); // Stack pointer
    
    reg pc_ld;
    reg [ADDR_WIDTH - 1 : 0] pc_in;
    reg pc_inc;

    register #(ADDR_WIDTH) pc_reg (
        .clk(clk),
        .rst_n(rst_n),
        .cl(1'b0),
        .ld(pc_ld),
        .in(pc_in),
        .inc(pc_inc),
        .dec(1'b0),
        .sr(1'b0),
        .ir(1'b0),
        .sl(1'b0),
        .il(1'b0),
        .out(pc)
    ); // Program counter

    reg ir_high_ld;
    reg [15:0] ir_high_in;
    wire [15:0] ir_high_out;

    register #(DATA_WIDTH) ir_high_reg (
        .clk(clk),
        .rst_n(rst_n),
        .cl(1'b0),
        .ld(ir_high_ld),
        .in(ir_high_in),
        .inc(1'b0),
        .dec(1'b0),
        .sr(1'b0),
        .ir(1'b0),
        .sl(1'b0),
        .il(1'b0),
        .out(ir_high_out)
    ); // Instruction register - higher bytes

    reg ir_low_ld;
    reg [15:0] ir_low_in;
    wire [15:0] ir_low_out;

    register #(DATA_WIDTH) ir_low_reg (
        .clk(clk),
        .rst_n(rst_n),
        .cl(1'b0),
        .ld(ir_low_ld),
        .in(ir_low_in),
        .inc(1'b0),
        .dec(1'b0),
        .sr(1'b0),
        .ir(1'b0),
        .sl(1'b0),
        .il(1'b0),
        .out(ir_low_out)
    ); // Instruction register - lower bytes

    reg acc_ld;
    reg [DATA_WIDTH - 1 : 0] acc_in;
    wire [DATA_WIDTH - 1 : 0] acc_out;

    register #(DATA_WIDTH) acc_reg (
        .clk(clk),
        .rst_n(rst_n),
        .cl(1'b0),
        .ld(acc_ld),
        .in(acc_in),
        .inc(1'b0),
        .dec(1'b0),
        .sr(1'b0),
        .ir(1'b0),
        .sl(1'b0),
        .il(1'b0),
        .out(acc_out)
    ); // Accumulator


    reg [2:0] alu_oc;
    reg [DATA_WIDTH - 1 : 0] alu_a;
    reg [DATA_WIDTH - 1 : 0] alu_b;
    wire [DATA_WIDTH - 1 : 0] alu_out;


    alu alu_reg(
        .oc(alu_oc),
        .a(alu_a),
        .b(alu_b),
        .f(alu_out)
    );

    localparam initial_state = 4'h0;
    localparam fetch_state = 4'h1;
    localparam decode_state = 4'h2;
    localparam get_first_direct_state = 4'h3;
    localparam get_first_indirect_state = 4'h4;
    localparam get_second_direct_state = 4'h5;
    localparam get_second_indirect_state = 4'h6;
    localparam get_third_direct_state = 4'h7;
    localparam get_third_indirect_state = 4'h8;
    localparam execute_alu_state = 4'h9;
    localparam store_from_acc_state = 4'hA;
    localparam std_out_state = 4'hB;
    localparam stop_out_first_state = 4'hC;
    localparam stop_out_second_state = 4'hD;
    localparam stop_out_third_state = 4'hE;
    localparam move_state = 4'hF;

    localparam MOV = 4'b0000;
    localparam ADD = 4'b0001;
    localparam SUB = 4'b0010;
    localparam MUL = 4'b0011;
    localparam DIV = 4'b0100;
    localparam IN = 4'b0111;
    localparam OUT = 4'b1000;
    localparam STOP = 4'b1111;

    reg [3:0] state_next, state_reg;
    reg [15:0] clk_counter_next, clk_counter_reg;
    reg [DATA_WIDTH - 1 : 0] out_next, out_reg;

    assign out = out_reg;

    always @(*) begin
        state_next = state_reg;
        clk_counter_next = clk_counter_reg;
        out_next = out_reg;
        
        mem_we = 1'b0;
        mem_addr = {ADDR_WIDTH{1'b0}};
        mem_data = {DATA_WIDTH{1'b0}};
        
        sp_in = {ADDR_WIDTH{1'b0}};
        sp_ld = 1'b0;

        pc_in = {ADDR_WIDTH{1'b0}};
        pc_ld = 1'b0;
        pc_inc = 1'b0;
        
        ir_high_in = {DATA_WIDTH{1'b0}};
        ir_high_ld = 1'b0;
        
        ir_low_in = {DATA_WIDTH{1'b0}};
        ir_low_ld = 1'b0;
        
        acc_in = {DATA_WIDTH{1'b0}};
        acc_ld = 1'b0;
        
        alu_oc = 3'b000;
        alu_a = {DATA_WIDTH{1'b0}};
        alu_b = {DATA_WIDTH{1'b0}};

        case (state_reg)
            initial_state: begin
                pc_ld = 1'b1;
                pc_in = 6'h8;

                sp_ld = 1'b1;
                sp_in = 2**ADDR_WIDTH - 1;

                acc_ld = 1'b1;
                acc_in = {DATA_WIDTH{1'b0}};

                clk_counter_next = 0;

                state_next = fetch_state;
            end
            fetch_state: begin
                if(clk_counter_reg == 0) begin
                    mem_we = 1'b0;
                    mem_addr = pc;

                    pc_inc = 1'b1;

                    clk_counter_next = clk_counter_reg + 1;
                end else if(clk_counter_reg == 1) begin
                    ir_low_ld = 1'b1;
                    ir_low_in = mem_in;

                    clk_counter_next = 0;
                    state_next = decode_state;
                end 
            end
            decode_state: begin
                case (ir_low_out[15:12])
                    MOV: begin
                        if(ir_low_out[3:0] == 4'h0) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[6:4]; // prepare 2nd op

                            if(!ir_low_out[7]) begin
                                state_next = get_second_direct_state;
                            end else begin
                                state_next = get_second_indirect_state;
                            end
                        end else begin
                            if(!clk_counter_reg) begin
                                mem_we = 1'b0;
                                mem_addr = pc; 
                                pc_inc = 1'b1;

                                clk_counter_next = clk_counter_reg + 1;
                            end else begin
                                ir_high_ld = 1'b1;
                                ir_high_in = mem_in;

                                clk_counter_next = 0;

                                mem_we = 1'b0;
                                mem_addr = ir_low_out[10:8];
                                state_next = move_state;
                            end
                        end
                    end
                    ADD, SUB, MUL: begin
                        mem_we = 1'b0;
                        mem_addr = ir_low_out[6:4]; // prepare 2nd op

                        if(!ir_low_out[7]) begin
                            state_next = get_second_direct_state;
                        end else begin
                            state_next = get_second_indirect_state;
                        end
                    end
                    DIV: begin
                        state_next = fetch_state;
                    end
                    IN: begin
                        acc_ld = 1'b1;
                        acc_in = in;

                        state_next = store_from_acc_state;
                    end
                    OUT: begin
                        if(!ir_low_out[11]) begin
                            state_next = get_first_direct_state;
                        end else begin
                            state_next = get_first_indirect_state;
                        end
                    end
                    STOP: begin
                        if(ir_low_out[10:8]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[10:8];

                            state_next = stop_out_first_state;
                        end else if(ir_low_out[6:4]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[6:4];

                            state_next = stop_out_second_state;
                        end else if(ir_low_out[2:0]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[2:0];

                            state_next = stop_out_third_state;
                        end else begin
                            
                        end
                    end
                    default: begin
                        
                    end
                endcase
            end
            get_first_direct_state: begin
                mem_we = 1'b0;
                mem_addr = ir_low_out[10:8]; // prepare 1st op, available in mem_in in next clk

                case (ir_low_out[15:12])
                    ADD, SUB, MUL: begin
                        state_next = store_from_acc_state;
                    end
                    OUT: begin
                        state_next = std_out_state;
                    end
                    default: begin
                        
                    end
                endcase
            end
            get_first_indirect_state: begin
                mem_we = 1'b0;
                mem_addr = ir_low_out[10:8]; // prepare 1st op, available in mem_in in next clk

                case (ir_low_out[15:12])
                    ADD, SUB, MUL: begin
                        state_next = store_from_acc_state;
                    end
                    OUT: begin
                        state_next = std_out_state;
                    end
                    default: begin
                        
                    end
                endcase
            end
            get_second_direct_state: begin
                acc_ld = 1'b1;
                acc_in = mem_in; // set 2nd operand in acc

                case (ir_low_out[15:12])
                    MOV: begin
                        state_next = store_from_acc_state;
                    end 
                    default: begin
                        if(!ir_low_out[3]) begin
                            state_next = get_third_direct_state;
                        end else begin
                            state_next = get_third_indirect_state;
                        end
                    end
                endcase
            end
            get_second_indirect_state: begin
                mem_we = 1'b0;
                mem_addr = mem_in;

                state_next = get_second_direct_state;
            end
            get_third_direct_state: begin
                mem_we = 1'b0;
                mem_addr = ir_low_out[2:0]; // prepare 3rd op

                state_next = execute_alu_state;
            end
            get_third_indirect_state: begin
                if(!clk_counter_reg) begin
                    mem_we = 1'b0;
                    mem_addr = ir_low_out[2:0]; // get 3rd op addr

                    clk_counter_next = clk_counter_reg + 1;
                end else begin
                    mem_we = 1'b0;
                    mem_addr = mem_in;

                    clk_counter_next = 0;
                    state_next = execute_alu_state;
                end
            end
            execute_alu_state: begin
                alu_a = acc_out;
                alu_b = mem_in;

                case (ir_low_out[15:12])
                    ADD: begin
                        alu_oc = 3'b000;
                    end
                    SUB: begin
                        alu_oc = 3'b001;
                    end
                    MUL: begin
                        alu_oc = 3'b010;
                    end
                    default: begin
                        // error
                    end
                endcase
                
                acc_ld = 1'b1;
                acc_in = alu_out;

                if(!ir_low_out[11]) begin
                    state_next = get_first_direct_state;
                end else begin
                    state_next = get_first_indirect_state;
                end
            end
            store_from_acc_state: begin
                mem_we = 1'b1;
                mem_data = acc_out;

                if(!ir_low_out[11]) begin
                    mem_addr = ir_low_out[10:8];
                end else begin
                    mem_addr = mem_in;
                end
                state_next = fetch_state;
            end
            std_out_state: begin
                if(!ir_low_out[11]) begin
                    out_next = mem_in;
                    
                    state_next = fetch_state;
                end else begin
                    if(!clk_counter_reg) begin
                        mem_we = 1'b0;
                        mem_addr = mem_in;

                        clk_counter_next = clk_counter_reg + 1;
                    end else begin
                        out_next = mem_in;
                    
                        clk_counter_next = 0;
                        state_next = fetch_state;
                    end
                end
            end
            stop_out_first_state: begin
                if(!clk_counter_reg) begin
                    if(!ir_low_out[11]) begin
                        out_next = mem_in;

                        clk_counter_next = 0;

                        if(ir_low_out[6:4]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[6:4];

                            state_next = stop_out_second_state;
                        end else if(ir_low_out[2:0]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[2:0];

                            state_next = stop_out_third_state;
                        end
                    end else begin
                        mem_we = 1'b0;
                        mem_addr = mem_in;

                        clk_counter_next = clk_counter_reg + 1;
                    end
                end else begin
                    out_next = mem_in;

                    clk_counter_next = 0;
                    
                    if(ir_low_out[6:4]) begin
                        mem_we = 1'b0;
                        mem_addr = ir_low_out[6:4];

                        state_next = stop_out_second_state;
                    end else if(ir_low_out[2:0]) begin
                        mem_we = 1'b0;
                        mem_addr = ir_low_out[2:0];

                        state_next = stop_out_third_state;
                    end
                end
            end
            stop_out_second_state: begin
                if(!clk_counter_reg) begin
                    if(!ir_low_out[7]) begin
                        out_next = mem_in;
                    
                        clk_counter_next = 0;

                        if(ir_low_out[2:0]) begin
                            mem_we = 1'b0;
                            mem_addr = ir_low_out[2:0];

                            state_next = stop_out_third_state;
                        end
                    end else begin
                        mem_we = 1'b0;
                        mem_addr = mem_in;

                        clk_counter_next = clk_counter_reg + 1;
                    end
                end else begin
                    out_next = mem_in;
                    
                    clk_counter_next = 0;

                    if(ir_low_out[2:0]) begin
                        mem_we = 1'b0;
                        mem_addr = ir_low_out[2:0];

                        state_next = stop_out_third_state;
                    end
                end
            end
            stop_out_third_state: begin
                if(!clk_counter_reg) begin
                    if(!ir_low_out[3]) begin
                        out_next = mem_in;
                    
                        clk_counter_next = 0;
                    end else begin
                        mem_we = 1'b0;
                        mem_addr = mem_in;

                        clk_counter_next = clk_counter_reg + 1;
                    end
                end else begin
                    out_next = mem_in;
                    
                    clk_counter_next = 0;
                end
            end
            move_state: begin
                mem_we = 1'b1;
                mem_data = ir_high_out;

                if(!ir_low_out[11]) begin
                    mem_addr = ir_low_out[10:8];
                end else begin
                    mem_addr = mem_in;
                end

                state_next = fetch_state;
            end
            default: begin
                
            end
        endcase
    end

    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            state_reg <= 3'h0;
            clk_counter_reg <= 16'h0000;
            out_reg <= {DATA_WIDTH{1'b0}};
        end else begin
            state_reg <= state_next;
            clk_counter_reg <= clk_counter_next;
            out_reg <= out_next;
        end
    end


endmodule