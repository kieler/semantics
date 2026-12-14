
package de.cau.cs.kieler.sccharts.processors.json;

import javax.annotation.processing.Generated;
import com.google.gson.annotations.Expose;
import com.google.gson.annotations.SerializedName;

@Generated("jsonschema2pojo")
public class For {

    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("indexVar")
    @Expose
    private String indexVar;
    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("from")
    @Expose
    private int from;
    /**
     * 
     * (Required)
     * 
     */
    @SerializedName("to")
    @Expose
    private int to;

    /**
     * 
     * (Required)
     * 
     */
    public String getIndexVar() {
        return indexVar;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setIndexVar(String indexVar) {
        this.indexVar = indexVar;
    }

    /**
     * 
     * (Required)
     * 
     */
    public int getFrom() {
        return from;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setFrom(int from) {
        this.from = from;
    }

    /**
     * 
     * (Required)
     * 
     */
    public int getTo() {
        return to;
    }

    /**
     * 
     * (Required)
     * 
     */
    public void setTo(int to) {
        this.to = to;
    }

}
