VARYING vec3 worldP;
VARYING vec3 worldN;
VARYING vec4 finish;
VARYING vec3 obj;
void MAIN(){
    vec3 n=normalize(worldN);
    vec3 v=normalize(CAMERA_POSITION-worldP);
    if(dot(n,v)<0.)n=-n;
    vec3 r=reflect(-v,n);
    float edge=pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 light=normalize(vec3(.48,.91,.35));
    vec3 fill=normalize(vec3(-.72,.46,-.81));
    float l=max(dot(n,light),0.);
    float k=max(dot(n,fill),0.);
    float metal=step(.16,finish.a)*(1.-step(.4,finish.a));
    float rubber=step(.4,finish.a)*(1.-step(.6,finish.a));
    vec3 base=finish.rgb;
    if(clay)base=vec3(.69,.7,.705)*(.78+.36*length(base));
    float ao=.67+.33*smoothstep(-.05,1.,worldP.y-deck);
    vec3 col=base*(vec3(.51,.553,.6)+vec3(.59,.55,.49)*l+.33*k+max(n.y,0.)*.095);
    float spec=pow(max(0.,dot(r,light)),23.)+.62*pow(max(0.,dot(r,fill)),12.);
    col+=(spec*(.169+metal*.25)+(.164+.24*metal)*edge)*vec3(.85,.926,1.)*(1.-rubber*.66);
    col+=metal*vec3(.174,.192,.212)*smoothstep(.0,.25,r.y);
    if(!clay && finish.a>.63 && finish.a<.84){
        col=vec3(.037,.081,.099)+vec3(.19,.328,.408)*smoothstep(-.35,.67,r.y)+.24*edge;
        col+=vec3(.21,.24,.25)*smoothstep(.91,.935,abs(dot(normalize(r.xz),vec2(.8,.6))))*smoothstep(.03,.46,r.y);
    }
    if(!clay && finish.a>.92)col=base*1.25;
    if(!clay && !studio && finish.a<.62){
        vec2 uv=vec2(obj.x+.77*obj.z,obj.y+.414*obj.z);
        vec3 dirt=texture(scuff,uv*.4).rgb;
        float dust=clamp(1.42-(worldP.y-deck)*.572,0.,1.)*(.06+.215*dirt.b);
        col=mix(col,vec3(.33,.283,.218),dust);
        col*=.83+.28*dirt.b;
        col*=vec3(.838,.877,.914)+.107*abs(sin(worldP.x*.42));
        if(metal>.5)col*=.82+.225*texture(scuff,uv*vec2(.29,8.)).b;
    }
    col=mix(col,vec3(.11,.88,.86),accent*.55);
    FRAGCOLOR=vec4(col*ao*fade,transparency);
}
