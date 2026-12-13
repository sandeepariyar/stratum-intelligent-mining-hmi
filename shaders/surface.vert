VARYING vec3 worldP;
VARYING vec3 worldN;
VARYING vec4 finish;
VARYING vec3 obj;
void MAIN(){
    worldP=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    worldN=NORMAL_MATRIX*NORMAL;
    finish=COLOR;obj=VERTEX;
    POSITION=MODELVIEWPROJECTION_MATRIX*vec4(VERTEX,1.);
}
