VARYING vec3 worldP;
VARYING vec3 worldN;
VARYING vec4 finish;
void MAIN(){
    vec2 p=worldP.xz;
    float dist=length(p);
    vec2 g=abs(fract(p-.5)-.5)/max(fwidth(p),vec2(.0001));
    float line=1.-min(1.,min(g.x,g.y));
    vec3 col=mix(vec3(.21,.26,.289),vec3(.076,.097,.119),smoothstep(.0,15.,dist));
    col+=.059*line*(1.-smoothstep(5.,16.,dist));
    float a=abs(p.x)-1.95,b=abs(p.y)-1.14;
    float oc=.83*exp(-.094*p.x*p.x-.33*p.y*p.y)+.79*exp(-2.51*a*a-4.9*b*b);
    col*=1.-min(.92,oc);
    FRAGCOLOR=vec4(col,1.);
}
